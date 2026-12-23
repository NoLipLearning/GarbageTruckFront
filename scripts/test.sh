#!/usr/bin/env bash
# Run the GUT suite headless. Usage: scripts/test.sh  (GODOT env var overrides the binary)
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/../game"
# First run imports assets and registers GUT's class names.
"$GODOT" --headless --import >/dev/null 2>&1 || true
# --fixed-fps runs game time as fast as the machine allows, so bot play-throughs take seconds.
"$GODOT" --headless --fixed-fps 60 -s res://addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json -gexit
