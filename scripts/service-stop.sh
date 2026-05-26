#!/bin/bash
# service-stop.sh
# Called before maintenance or migration.
#
# Update SERVICE_NAME for your service.

set -euo pipefail

SERVICE_NAME=""           # systemd service name e.g. discord-bot

if [ -z "$SERVICE_NAME" ]; then
  echo "SERVICE_NAME is not set — please configure service-stop.sh."
  exit 1
fi

echo "Stopping $SERVICE_NAME..."
sudo systemctl stop "$SERVICE_NAME"
echo "$SERVICE_NAME stopped."