#!/usr/bin/env bash
# Runs every GUT test headless. Used locally and in CI.
# Set GODOT to the Godot 4.7 binary if it isn't found automatically.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ -z "${GODOT:-}" ]]; then
  if command -v godot >/dev/null 2>&1; then
    GODOT=godot
  elif [[ -x "/Applications/Godot.app/Contents/MacOS/Godot" ]]; then
    GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
  else
    echo "Godot not found. Install it (brew install --cask godot) or set GODOT=/path/to/godot" >&2
    exit 1
  fi
fi

# Import once so class_name scripts are registered.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

"$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json
