#!/usr/bin/env bash
# --------------------------------------------------------
# start.sh — launch Hermes interactive chat
#
# Usage:
#   aws-runas -E <your-aws-profile> ./start.sh
#
# This drops you into an interactive Hermes chat session
# inside the container, with AWS creds from aws-runas.
# --------------------------------------------------------
set -euo pipefail

# Source .env for integrations (not needed for AWS — that's from aws-runas -E)
if [ -f .env ]; then
  export $(grep -v '^#' .env | grep -v '^$' | xargs)
fi

# Ensure placeholder dirs exist so Docker bind mounts don't error
mkdir -p /tmp/placeholder1 /tmp/placeholder2 /tmp/placeholder3

# Mount the Hermes config into the data volume on first run
if [ -f hermes-data/config.yaml ]; then
  echo "[INFO] Using hermes-data/config.yaml"
fi

exec docker-compose run --rm hermes
