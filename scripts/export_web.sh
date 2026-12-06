#!/usr/bin/env bash
# Exports the browser build to build/web/ (open build/web/index.html through a local web server).
# Needs Godot's export templates (Godot → Editor → Manage Export Templates → Download).
#   scripts/export_web.sh && python3 -m http.server -d build/web 8000
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/find_godot.sh

mkdir -p build/web
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Web" build/web/index.html
ls -la build/web
