#!/usr/bin/env bash
set -u
GODOT="${GODOT:-godot}"
fail=0
passed=0
for t in test/test_*.gd; do
  echo "== $t"
  if timeout 300 "$GODOT" --headless --path . -s "res://$t"; then
    passed=$((passed + 1))
  else
    echo "FAILED: $t"
    fail=$((fail + 1))
  fi
done
echo "=== SUMMARY: $passed passed, $fail failed ==="
if [ "$fail" -gt 0 ]; then
  exit 1
fi
exit 0
