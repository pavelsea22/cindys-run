#!/usr/bin/env bash
# Runs every GUT test headless: unit, integration and replay tests. Used locally and in CI.
# Set GODOT to the Godot 4.7 binary if it isn't found automatically.
# --fixed-fps 60 runs physics as fast as possible instead of in real time.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/find_godot.sh

# Import once so class_name scripts are registered.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

"$GODOT" --headless --fixed-fps 60 --path . -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json
