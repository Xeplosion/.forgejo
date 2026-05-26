#!/bin/bash
# service-stop.sh
# Called before maintenance or migration.
# For PHP sites this typically means putting up a maintenance page.
#
# Update SITE_NAME and DEPLOY_PATH for your site.

set -euo pipefail

SITE_NAME=""
DEPLOY_PATH="/var/www/$SITE_NAME"

if [ -z "$SITE_NAME" ]; then
  echo "SITE_NAME is not set — please configure service-stop.sh."
  exit 1
fi

echo "service-stop.sh is not configured yet — please implement this script."
exit 1

# Example — swap current symlink to a maintenance page:
#   ln -sfn "$DEPLOY_PATH/maintenance" "$DEPLOY_PATH/current"
#   sudo systemctl reload nginx