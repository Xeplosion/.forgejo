#!/bin/bash
# service-start.sh
# Called by deploy-production.yml after a successful pull.
# Sets up the virtual environment and restarts the systemd service.
#
# The service unit file should reference the venv Python directly:
#
#   [Service]
#   ExecStart=/opt/<service-name>/venv/bin/python -m <module>
#   WorkingDirectory=/opt/<service-name>
#   User=<service-user>
#   Restart=always
#
# This is cleaner than activating the venv in a shell script — systemd
# handles the environment directly.
#
# Update the variables below for your service.

set -euo pipefail

SERVICE_NAME=""           # systemd service name e.g. discord-bot
DEPLOY_PATH=""            # e.g. /opt/discord-bot
VENV_PATH="$DEPLOY_PATH/venv"

if [ -z "$SERVICE_NAME" ] || [ -z "$DEPLOY_PATH" ]; then
  echo "SERVICE_NAME and DEPLOY_PATH must be set — please configure service-start.sh."
  exit 1
fi

echo "Setting up virtual environment at $VENV_PATH..."
if [ ! -d "$VENV_PATH" ]; then
  python3 -m venv "$VENV_PATH"
fi

echo "Installing dependencies..."
"$VENV_PATH/bin/pip" install --upgrade pip
"$VENV_PATH/bin/pip" install -e ".[dev]" --no-deps
"$VENV_PATH/bin/pip" install -e "." 

echo "Restarting $SERVICE_NAME..."
sudo systemctl restart "$SERVICE_NAME"

echo "Service $SERVICE_NAME restarted successfully."