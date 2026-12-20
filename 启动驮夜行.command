#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bundle="$root/build/tuoye/驮夜行.app"
if [[ -z "${GODOT_BIN:-}" && -x "$bundle/Contents/MacOS/驮夜行" && $# -eq 0 ]]; then
  exec /usr/bin/open "$bundle"
fi

engine="${GODOT_BIN:-$root/tools/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$engine" ]]; then
  engine="$(command -v godot || true)"
fi
if [[ -z "$engine" ]]; then
  echo "请先在本机准备 Godot 4.4.1，或直接打开已导出的《驮夜行》应用。" >&2
  exit 1
fi
"$engine" --headless --path "$root/tuoye" --import --quit
exec "$engine" --path "$root/tuoye" "$@"
