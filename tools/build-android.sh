#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
engine="${LITTLECHAMP_GODOT:-.tools/Godot.app/Contents/MacOS/Godot}"
mkdir -p dist
"$engine" --headless --editor --path . --import --quit
"$engine" --headless --path . --export-debug Android dist/LittleChamp.apk
test -s dist/LittleChamp.apk
printf 'APK: %s/dist/LittleChamp.apk\n' "$PWD"
