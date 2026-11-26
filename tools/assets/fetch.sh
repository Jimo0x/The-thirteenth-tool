#!/usr/bin/env bash
# Downloads the CC0 Gothicvania packs (Ansimuz, OpenGameArt) and copies the files the game uses
# into godot/assets/gothicvania/. The copies are committed; rerun only to add or refresh files.
# Licences and URLs: CREDITS.md. Manifest: tools/assets/manifest.tsv.
set -euo pipefail

for tool in curl python3 sha256sum; do
  command -v "$tool" >/dev/null || { echo "fetch: '$tool' is required but not installed" >&2; exit 1; }
done

root="$(cd "$(dirname "$0")/../.." && pwd)"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/umbral-hollow/assets"
mkdir -p "$cache"

# archive name, sha256, url
archives=(
  "patreon.zip 081a88f814d1c38b57a97af3659723bb15ed655e00847fcba0d8c08f4b98757f https://opengameart.org/sites/default/files/%20gothicvania%20patreon%20collection.zip"
  "magic9.zip a69e64a0345832a6a68da88fbb34bbb0ba784c1173f8a88205041eb7721be18d https://opengameart.org/sites/default/files/magic_pack_9_files.zip"
)

for entry in "${archives[@]}"; do
  read -r name sum url <<<"$entry"
  file="$cache/$name"
  if [[ ! -f "$file" ]] || ! echo "$sum  $file" | sha256sum -c --quiet - 2>/dev/null; then
    curl -fL --retry 3 "$url" -o "$file"
    echo "$sum  $file" | sha256sum -c --quiet - \
      || { echo "fetch: $name does not match its pinned sha256; the upstream file changed, check it then update the hash" >&2; exit 1; }
  fi
done

python3 -I - "$cache" "$root/tools/assets/manifest.tsv" "$root/godot/assets/gothicvania" <<'EOF'
import sys, zipfile
from pathlib import Path

cache, manifest, out = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
for line in manifest.read_text().splitlines():
    if not line.strip() or line.startswith("#"):
        continue
    archive, member, dest = line.split("\t")
    target = out / dest
    target.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(cache / archive) as z:
        target.write_bytes(z.read(member))
    print(dest)
EOF
python3 -I "$root/tools/assets/bare_hero.py" "$root/godot/assets/gothicvania/hero"
