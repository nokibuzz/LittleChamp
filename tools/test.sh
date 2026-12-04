#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
engine="${LITTLECHAMP_GODOT:-.tools/Godot.app/Contents/MacOS/Godot}"
"$engine" --headless --editor --path . --import --quit
"$engine" --headless --path . tests/integration.tscn
