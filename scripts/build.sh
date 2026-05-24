#!/bin/bash
# build.sh
# Called by release.yml to produce build artifacts for the release.
# Output files should be placed in the ./dist directory.
# The release workflow will attach everything in ./dist to the Forgejo release.
#
# Examples (Godot):
#   godot --headless --export-release "Windows Desktop" ./dist/MyGame.exe
#   godot --headless --export-release "Linux/X11" ./dist/MyGame.x86_64
#
# Examples (.NET):
#   dotnet publish -c Release -o ./dist
#
# Examples (Node):
#   npm run build
#   cp -r ./build ./dist

mkdir -p dist
echo "build.sh is not configured yet — please implement this script."
exit 1