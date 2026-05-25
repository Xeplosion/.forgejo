#!/bin/bash
# build.sh
# Called by release.yml to produce build artifacts for the release.
# Output files should be placed in the ./dist directory.
#
# Examples (TypeScript compile):
#   npm ci
#   npm run build
#
# Examples (bundled frontend with Vite):
#   npm ci
#   npm run build
#   cp -r ./dist ./dist
#
# Examples (static site):
#   npm ci
#   npm run build
#   cp -r ./out ./dist

set -euo pipefail

mkdir -p dist
echo "build.sh is not configured yet — please implement this script."
exit 1