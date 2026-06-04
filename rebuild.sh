#!/usr/bin/env bash
# --------------------------------------------------------
# rebuild.sh — rebuild the Docker image (e.g. after updates)
# --------------------------------------------------------
set -euo pipefail
docker-compose build --no-cache
echo "[INFO] Rebuild complete. Run ./start.sh to launch."
