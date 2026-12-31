#!/usr/bin/env bash
# Run from any directory. One disposable profile per test, no player saves.
set -eu
cd "$(dirname "$0")/.."
gd=${GODOT:-godot}
if ! command -v "$gd" >/dev/null && [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
  gd=/Applications/Godot.app/Contents/MacOS/Godot
fi
root=$(mktemp -d "${TMPDIR:-/tmp}/ashline-test.XXXXXXXX")
echo "Test logs in $root"
export ASHLINE_TEST_DIR="$root"
"$gd" --headless --path game --editor --quit --log-file "$root/import.log" >"$root/import.out" 2>&1
if [ "$#" = 0 ]; then set -- game/tests/*.gd; fi
failed=0
for script in "$@"; do
  testname=$(basename "$script" .gd)
  export ASHLINE_TEST_DIR="$root/$testname"
  mkdir -p "$ASHLINE_TEST_DIR"
  out="$root/$testname.out"
  status=0
  "$gd" --headless --path game --script "res://tests/$testname.gd" --log-file "$root/$testname.log" >"$out" 2>&1 || status=$?
  # A GDScript runtime error can leave a test running to completion with exit 0.
  if [ "$status" -ne 0 ] || grep -E 'SCRIPT ERROR:|^ERROR:' "$out" | grep -v 'ret != noErr' >/dev/null; then
    echo "FAIL $testname ($status)"
    grep -E -A2 'SCRIPT ERROR:|^ERROR:' "$out" | grep -v 'ret != noErr' | head -12 || true
    failed=$((failed+1))
  else
    printf 'PASS %-20s ' "$testname"
    grep -vE 'ret != noErr|get_system_ca_certificates|^$' "$out" | tail -1
  fi
done
echo "$# scripts, $failed failed"
test "$failed" -eq 0
