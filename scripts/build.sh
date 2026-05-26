#!/bin/bash
# build.sh
# Called by release.yml to produce build artifacts.
# For PHP projects this is typically frontend asset compilation.
# Output files should be placed in ./dist.
#
# Examples:
#   npm ci && npm run build && cp -r public/build dist/
#   composer install --no-dev && zip -r dist/release.zip src public composer.json

set -euo pipefail

mkdir -p dist
echo "build.sh is not configured yet — please implement this script."
exit 1