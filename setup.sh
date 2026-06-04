#!/usr/bin/env bash
set -euo pipefail

echo ""
echo "========================================"
echo "  hermes-sre — first-time setup"
echo "========================================"
echo ""

# 1. Check prerequisites
for cmd in docker docker-compose aws-runas; do
  if ! command -v "$cmd" &>/dev/null; then
    echo "[WARN] '$cmd' not found — make sure it is installed and on your PATH"
  else
    echo "[OK]   $cmd found"
  fi
done

# 2. Create .env if not present
if [ ! -f .env ]; then
  cp .env.example .env
  echo ""
  echo "[INFO] Created .env from .env.example"
  echo "       Edit .env now and fill in your tokens, then re-run ./start.sh"
else
  echo "[OK]   .env already exists"
fi

# 3. Ensure the Hermes config directory exists and copy config template
mkdir -p hermes-data
if [ ! -f hermes-data/config.yaml ]; then
  cp hermes-config/config.yaml hermes-data/config.yaml
  echo "[INFO] Copied config template to hermes-data/config.yaml"
  echo "       Edit hermes-data/config.yaml to customise Hermes settings"
else
  echo "[OK]   hermes-data/config.yaml already exists"
fi

# 4. Build the Docker image
echo ""
echo "[INFO] Building Docker image (this may take a few minutes the first time)..."
docker-compose build

echo ""
echo "========================================"
echo "  Setup complete!"
echo ""
echo "  Next steps:"
echo "   1. Edit .env with your tokens/paths"
echo "   2. Run:  aws-runas -E <your-profile> ./start.sh"
echo "   3. To configure Slack/Teams gateway, inside the container run:"
echo "        hermes gateway setup"
echo "   4. To start the gateway as a background service:"
echo "        aws-runas -E <your-profile> ./start-gateway.sh"
echo "========================================"
