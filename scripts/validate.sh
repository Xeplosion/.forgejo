#!/bin/bash
# validate.sh
# Called by ci-php.yml to verify the project before deploy.
#
# Extend with additional checks as needed.

set -euo pipefail

echo "Installing dependencies..."
composer install --no-interaction --prefer-dist

echo "Running PHP syntax check..."
find src public -name "*.php" -exec php -l {} \;

echo "Checking for vulnerable dependencies..."
composer audit