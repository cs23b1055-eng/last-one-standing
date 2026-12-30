#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if command -v godot >/dev/null 2>&1; then
  exec godot --path "$DIR" "$@"
elif command -v godot4 >/dev/null 2>&1; then
  exec godot4 --path "$DIR" "$@"
elif [ -x "$HOME/.local/bin/godot" ]; then
  exec "$HOME/.local/bin/godot" --path "$DIR" "$@"
else
  echo "Godot 4 not found. Install Godot 4.8+ and run: godot --path \"$DIR\"" >&2
  exit 1
fi
