#!/usr/bin/env bash
# Builds the releases into dist/linux/ and dist/windows/. Needs tools/fetch_godot.sh to have run
# (editor + export templates).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
godot="$root/tools/godot/godot"
[[ -x "$godot" ]] || { echo "export: $godot not found; run tools/fetch_godot.sh first" >&2; exit 1; }

build() {  # preset, output path
  mkdir -p "$(dirname "$2")"
  rm -f "$2"
  "$godot" --headless --path "$root/godot" --export-release "$1" "$2"
  # Godot exits 0 even when the templates are missing, so check the result itself.
  [[ -s "$2" ]] || { echo "export: no $1 build produced; run tools/fetch_godot.sh to install the export templates" >&2; exit 1; }
  echo "export: $2"
}

build Linux "$root/dist/linux/umbral-hollow.x86_64"
build Windows "$root/dist/windows/the-thirteenth-toll.exe"
