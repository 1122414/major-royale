#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
godot_bin="${GODOT_BIN:-$project_root/tools/Godot.app/Contents/MacOS/Godot}"
output_dir="${1:-$project_root/build/visual-regression}"

if [[ ! -x "$godot_bin" ]]; then
  echo "未找到可执行 Godot：$godot_bin" >&2
  exit 1
fi

mkdir -p "$output_dir"
for resolution in 1280x720 1600x900 1920x1080; do
  for screen in menu world prep map battle summary progression achievements settings; do
    target="$output_dir/${screen}_${resolution}.png"
    "$godot_bin" \
      --path "$project_root" \
      --audio-driver Dummy \
      --rendering-method gl_compatibility \
      --windowed \
      --resolution "$resolution" \
      --scene "$project_root/tests/visual_extraction_runner.tscn" \
      -- \
      "--screen=$screen" \
      "--output=$target"
    test -s "$target"
  done
done

echo "模因远征视觉回归已生成：$output_dir"
