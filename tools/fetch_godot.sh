#!/usr/bin/env bash
# Installs the latest stable Godot 4 editor into tools/godot/ and its export templates.
set -euo pipefail

for tool in curl jq unzip; do
  command -v "$tool" >/dev/null || { echo "fetch_godot: '$tool' is required but not installed" >&2; exit 1; }
done

root="$(cd "$(dirname "$0")/.." && pwd)"
release_json="$(curl -fsSL https://api.github.com/repos/godotengine/godot/releases/latest)" \
  || { echo "fetch_godot: cannot query the GitHub releases API" >&2; exit 1; }
tag="$(jq -r .tag_name <<<"$release_json")"   # e.g. 4.4.1-stable
version="${tag%-stable}"
base="https://github.com/godotengine/godot/releases/download/$tag"

editor_dir="$root/tools/godot"
editor_bin="$editor_dir/Godot_v${tag}_linux.x86_64"
if [[ ! -x "$editor_bin" ]]; then
  mkdir -p "$editor_dir"
  curl -fL "$base/Godot_v${tag}_linux.x86_64.zip" -o "$editor_dir/editor.zip"
  unzip -oq "$editor_dir/editor.zip" -d "$editor_dir"
  rm "$editor_dir/editor.zip"
  chmod +x "$editor_bin"
fi
ln -sf "$(basename "$editor_bin")" "$editor_dir/godot"

templates_dir="$HOME/.local/share/godot/export_templates/$version.stable"
if [[ ! -d "$templates_dir" ]]; then
  tpz="$(mktemp --suffix=.tpz)"
  staging="$templates_dir.tmp"
  trap 'rm -rf "$tpz" "$staging"' EXIT
  curl -fL "$base/Godot_v${tag}_export_templates.tpz" -o "$tpz"
  # Extract aside and rename last, so a failure never leaves a half-filled $templates_dir.
  rm -rf "$staging"
  mkdir -p "$staging"
  unzip -oq "$tpz" -d "$staging"
  mv "$staging/templates" "$templates_dir"
fi

"$editor_dir/godot" --version
