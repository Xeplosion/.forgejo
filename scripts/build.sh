#!/bin/bash
# build.sh
# Called by release.yml to produce build artifacts.
# Output files should be placed in ./dist.
#
# Examples (Python package):
#   pip install build
#   python -m build --outdir dist/
#
# Examples (standalone binary with PyInstaller):
#   pip install pyinstaller
#   pyinstaller --onefile src/main.py --distpath dist/

set -euo pipefail

mkdir -p dist
echo "build.sh is not configured yet — please implement this script."
exit 1