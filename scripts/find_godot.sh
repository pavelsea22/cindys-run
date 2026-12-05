# Sourced by the other scripts: sets GODOT to the Godot 4.7 binary.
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
