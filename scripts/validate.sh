#!/bin/bash
# validate.sh
# Called by ci-node.yml to verify the project before build.
# Runs TypeScript type checking without emitting files.
#
# Extend with additional checks as needed:
#   npx tsc --noEmit          TypeScript type check
#   npm audit                 Check for vulnerable dependencies
#   npx depcheck              Check for unused dependencies

set -euo pipefail

echo "Running TypeScript type check..."
npx tsc --noEmit

echo "Checking for vulnerable dependencies..."
npm audit --audit-level=high