#!/usr/bin/env bash
# --------------------------------------------------------
# stop.sh — stop all hermes-sre containers
# --------------------------------------------------------
docker-compose down
echo "[INFO] hermes-sre stopped."
