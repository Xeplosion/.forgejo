#!/bin/bash
# validate.sh
# Called by ci-python.yml to verify the project before deploy.
#
# Extend with additional checks as needed.

set -euo pipefail

echo "Installing dependencies..."
python -m pip install --upgrade pip
pip install -e ".[dev]"

echo "Running ruff format check..."
ruff format --check .

echo "Running ruff lint check..."
ruff check .

echo "Running type check..."
# Uncomment when mypy is added to dev dependencies:
# mypy src/