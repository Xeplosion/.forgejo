#!/bin/bash
# service-start.sh
# Called by deploy-production.yml after a successful pull.
# Implements the symlink-based release deployment strategy.
#
# Directory structure on server:
#   /var/www/<site>/
#   ├── releases/         versioned release directories
#   │   ├── v1.0.0/
#   │   └── v1.1.0/
#   ├── shared/           persistent files symlinked into each release
#   │   ├── .env
#   │   └── storage/
#   └── current -> releases/v1.1.0/   symlink nginx points to
#
# Nginx serves from: /var/www/<site>/current/public/
#
# Update the variables below for your site.

set -euo pipefail

SITE_NAME=""                          # e.g. xegames or brgutah
DEPLOY_PATH="/var/www/$SITE_NAME"
RELEASE_VERSION="${RELEASE_TAG:-$(date +%Y%m%d%H%M%S)}"
RELEASE_PATH="$DEPLOY_PATH/releases/$RELEASE_VERSION"
SHARED_PATH="$DEPLOY_PATH/shared"
CURRENT_LINK="$DEPLOY_PATH/current"
KEEP_RELEASES=5                       # number of old releases to keep

if [ -z "$SITE_NAME" ]; then
  echo "SITE_NAME is not set — please configure service-start.sh."
  exit 1
fi

echo "Creating release directory $RELEASE_PATH..."
mkdir -p "$RELEASE_PATH"

echo "Copying application files..."
rsync -av --exclude='.git' \
  --exclude='releases' \
  --exclude='shared' \
  --exclude='vendor' \
  /home/cicd/$(basename "$DEPLOY_PATH")/ "$RELEASE_PATH/"

echo "Installing composer dependencies..."
cd "$RELEASE_PATH"
composer install --no-interaction --prefer-dist --no-dev --optimize-autoloader

echo "Linking shared files..."
# Add symlinks for any shared files your app needs
# Example:
#   ln -sfn "$SHARED_PATH/.env" "$RELEASE_PATH/.env"
#   ln -sfn "$SHARED_PATH/storage" "$RELEASE_PATH/storage"

echo "Flipping symlink to new release..."
ln -sfn "$RELEASE_PATH" "$CURRENT_LINK"

echo "Reloading services..."
sudo systemctl reload php8.3-fpm
sudo systemctl reload nginx

echo "Cleaning up old releases (keeping $KEEP_RELEASES)..."
ls -dt "$DEPLOY_PATH/releases"/*/ | tail -n +$((KEEP_RELEASES + 1)) | xargs rm -rf

echo "Deployed $RELEASE_VERSION successfully."