#!/usr/bin/env bash
# Re-simulates replays from their recorded inputs and overwrites the expected paths.
# Run this only when a feel change is intended, then commit the .json diffs with it.
#   scripts/rerecord_replays.sh                          # every replay in tests/replays/
#   scripts/rerecord_replays.sh res://tests/replays/x.json   # just one
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/find_godot.sh

"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
if [[ $# -gt 0 ]]; then
  "$GODOT" --headless --fixed-fps 60 --path . -s tools/rerecord_replays.gd -- "$@"
else
  "$GODOT" --headless --fixed-fps 60 --path . -s tools/rerecord_replays.gd
fi
git --no-pager diff --stat -- tests/replays/ 2>/dev/null || true
