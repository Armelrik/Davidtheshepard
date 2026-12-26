#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path . --editor --import --quit
"$GODOT" --headless --path . --quit-after 120
"$GODOT" --headless --path . --script res://tests/smoke.gd
"$GODOT" --headless --path . --fixed-fps 60 --script res://tests/playthrough.gd
"$GODOT" --headless --path . --fixed-fps 60 --script res://tests/gameplay_player.gd
"$GODOT" --headless --path . --script res://tests/world_scene.gd
"$GODOT" --headless --path . --fixed-fps 60 --script res://tests/flock_steering.gd
"$GODOT" --headless --path . --fixed-fps 60 --script res://tests/camera_controller.gd
"$GODOT" --headless --path . --script res://tests/mobile_controls.gd
