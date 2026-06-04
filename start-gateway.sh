#!/usr/bin/env bash
# --------------------------------------------------------
# start-gateway.sh — run Hermes as a background gateway
#
# This keeps Hermes connected to Slack/Teams continuously.
# Credentials need to be refreshed periodically via aws-runas.
#
# Usage:
#   aws-runas -E <your-profile> ./start-gateway.sh
# --------------------------------------------------------
set -euo pipefail

if [ -f .env ]; then
  export $(grep -v '^#' .env | grep -v '^$' | xargs)
fi

mkdir -p /tmp/placeholder1 /tmp/placeholder2 /tmp/placeholder3

echo "[INFO] Starting Hermes gateway in background..."

docker-compose run --rm --entrypoint "hermes gateway run" hermes
