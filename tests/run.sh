#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path . --editor --import --quit
"$GODOT" --headless --path . --quit-after 120
"$GODOT" --headless --path . --script res://tests/smoke.gd
"$GODOT" --headless --path . --fixed-fps 60 --script res://tests/playthrough.gd
for test in tests/*.gd; do
  case "$test" in tests/smoke.gd|tests/playthrough.gd) continue;; esac
  "$GODOT" --headless --path . --fixed-fps 60 --script "res://$test"
done
