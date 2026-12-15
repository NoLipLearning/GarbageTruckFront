#!/usr/bin/env bash
# Run the GUT suite headless. Usage: scripts/test.sh  (GODOT env var overrides the binary)
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/../game"
# First run imports assets and registers GUT's class names.
"$GODOT" --headless --import >/dev/null 2>&1 || true
"$GODOT" --headless -s res://addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json -gexit
