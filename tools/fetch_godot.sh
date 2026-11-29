#!/usr/bin/env bash
# Installs the Godot editor the project is built with into tools/godot/, and its export templates.
set -euo pipefail

for tool in curl unzip python3; do
  command -v "$tool" >/dev/null || { echo "fetch_godot: '$tool' is required but not installed" >&2; exit 1; }
done

root="$(cd "$(dirname "$0")/.." && pwd)"
tag="4.7.2-stable"   # pinned: must match config/features in godot/project.godot
version="${tag%-stable}"
base="https://github.com/godotengine/godot/releases/download/$tag"

editor_dir="$root/tools/godot"
editor_bin="$editor_dir/Godot_v${tag}_linux.x86_64"
if [[ ! -x "$editor_bin" ]]; then
  mkdir -p "$editor_dir"
  # -C - resumes a partial editor.zip left by an interrupted run.
  curl -fL --http1.1 -C - "$base/Godot_v${tag}_linux.x86_64.zip" -o "$editor_dir/editor.zip"
  unzip -oq "$editor_dir/editor.zip" -d "$editor_dir"
  rm "$editor_dir/editor.zip"
  chmod +x "$editor_bin"
fi
ln -sf "$(basename "$editor_bin")" "$editor_dir/godot"

# Only the templates the export presets use: the full archive is 1.2 GB for every platform.
templates_dir="$HOME/.local/share/godot/export_templates/$version.stable"
mkdir -p "$templates_dir"
for template in linux_release.x86_64 windows_release_x86_64.exe; do
  [[ -f "$templates_dir/$template" ]] && continue
  python3 "$root/tools/fetch_zip_member.py" "$base/Godot_v${tag}_export_templates.tpz" \
    "templates/$template" "$templates_dir/$template"
  chmod +x "$templates_dir/$template"
done

"$editor_dir/godot" --version
