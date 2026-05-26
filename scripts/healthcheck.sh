#!/bin/bash
# healthcheck.sh
# Called by deploy.yml after service-start.sh to confirm the service came up.
# Reads GRACE_PERIOD, RETRIES, and ENDPOINT from environment, which are
# populated by deploy.yml from xegames.config.yml.
#
# For HTTP services: set endpoint in xegames.config.yml.
# For non-HTTP services: replace the curl block with a relevant check,
# for example: systemctl is-active --quiet myapp

GRACE_PERIOD=${GRACE_PERIOD:-15} # Debug comment - remove later!
RETRIES=${RETRIES:-3}
ENDPOINT=${ENDPOINT:-""}

echo "Waiting ${GRACE_PERIOD}s grace period..."
sleep "$GRACE_PERIOD"

if [ -n "$ENDPOINT" ]; then
  for i in $(seq 1 "$RETRIES"); do
    echo "Healthcheck attempt $i of $RETRIES..."
    if curl --silent --fail --max-time 10 "$ENDPOINT" > /dev/null; then
      echo "Healthcheck passed."
      exit 0
    fi
    sleep 5
  done
  echo "Healthcheck failed after $RETRIES attempts."
  exit 1
else
  echo "No endpoint configured — skipping HTTP healthcheck."
  echo "Implement a service-specific check here if needed."
  exit 0
fi