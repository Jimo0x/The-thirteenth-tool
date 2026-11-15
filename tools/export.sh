#!/usr/bin/env bash
# Builds the Linux release into dist/linux/. Needs tools/fetch_godot.sh to have run (editor + export templates).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
godot="$root/tools/godot/godot"
[[ -x "$godot" ]] || { echo "export: $godot not found; run tools/fetch_godot.sh first" >&2; exit 1; }

mkdir -p "$root/dist/linux"
rm -f "$root/dist/linux/umbral-hollow.x86_64"
"$godot" --headless --path "$root/godot" --export-release "Linux" "$root/dist/linux/umbral-hollow.x86_64"
# Godot exits 0 even when the templates are missing, so check the result itself.
[[ -x "$root/dist/linux/umbral-hollow.x86_64" ]] \
  || { echo "export: no binary produced; run tools/fetch_godot.sh to install the export templates" >&2; exit 1; }
echo "export: dist/linux/umbral-hollow.x86_64"
