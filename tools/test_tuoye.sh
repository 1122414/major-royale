#!/usr/bin/env bash
# Godot 个别渲染问题不会令进程失败，因此同时检查返回码、日志和每个用例的完成标记。
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
engine="${GODOT_BIN:-$root/tools/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$engine" ]]; then engine="$(command -v godot)"; fi
project="$root/tuoye"
output="$root/build/tuoye/checks"
mkdir -p "$output"

check_godot() {
  local label="$1" marker="$2"
  shift 2
  local log="$output/$label.log"
  if ! "$engine" --path "$project" --audio-driver Dummy "$@" >"$log" 2>&1 \
     || grep -Eq 'ERROR|^FAIL |ObjectDB instances leaked|resources still in use' "$log" \
     || ! grep -Eq "$marker" "$log"; then
    echo "未通过 $label  $log" >&2
    tail -40 "$log" >&2
    return 1
  fi
  grep -E "$marker" "$log" | tail -1
}

check_godot import 'Godot Engine' --headless --import --quit
for name in music battle aid journey atlas roads ascent records pilot opening pace tactics pressure raid interface features aid_ui logbook lesson playthrough; do
  label="$(printf '%s' "$name" | tr '[:lower:]' '[:upper:]')"
  check_godot "$name" "^$label .*failures=0" --headless --quit-after 4200 --script "res://tests/${name}_test.gd" -- --test
done
check_godot pressure_aid '^PRESSURE_AID .*failures=0' --headless --quit-after 4200 \
  --script res://tests/pressure_test.gd -- --test --aid
check_godot aid_route '^PLAYTHROUGH .*failures=0' --headless --quit-after 4200 \
  --script res://tests/playthrough_test.gd -- --test --aid
check_godot smoke 'TUOYE_SMOKE_OK' --headless --quit-after 300 -- --tuoye-smoke
if [[ "${1:-}" == "--visual" ]]; then
  for size in 960x540 1280x720 1440x900; do
    check_godot "visual-$size" '^INTERFACE .*failures=0' --windowed --resolution "$size" \
      --quit-after 1500 --script res://tests/interface_test.gd -- --test "--capture=$output/$size"
    check_godot "features-$size" '^FEATURES .*failures=0' --windowed --resolution "$size" \
      --quit-after 1700 --script res://tests/features_test.gd -- --test "--capture=$output/$size"
    check_godot "aid_ui-$size" '^AID_UI .*failures=0' --windowed --resolution "$size" \
      --quit-after 1000 --script res://tests/aid_ui_test.gd -- --test "--capture=$output/$size"
    check_godot "logbook-$size" '^LOGBOOK .*failures=0' --windowed --resolution "$size" \
      --quit-after 1500 --script res://tests/logbook_test.gd -- --test "--capture=$output/$size"
    check_godot "lesson-$size" '^LESSON .*failures=0' --windowed --resolution "$size" \
      --quit-after 1500 --script res://tests/lesson_test.gd -- --test "--capture=$output/$size"
  done
  check_godot live '^PLAYTHROUGH .*failures=0' --windowed --resolution 1280x720 \
    --quit-after 4200 --script res://tests/playthrough_test.gd -- --test "--capture=$output/playthrough"
  check_godot aid_live '^PLAYTHROUGH .*failures=0' --windowed --resolution 1280x720 \
    --quit-after 4200 --script res://tests/playthrough_test.gd -- --test --aid "--capture=$output/playthrough"
fi
echo "《驮夜行》检查通过。记录在 $output"
