#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/common.sh"
case "${1:---fixtures}" in
  --fixtures)
    docker build -f "$REPO_ROOT/demo/Dockerfile" -t purchasing-portal:local "$REPO_ROOT"
    docker tag purchasing-portal:local connector-hub:local
    echo "Built synthetic, in-memory HTTP fixtures; no application database or webhook worker."
    ;;
  --apps)
    : "${PURCHASING_PATH:?Set PURCHASING_PATH to your existing application checkout}"
    : "${CONNECTOR_PATH:?Set CONNECTOR_PATH to your existing application checkout}"
    docker build -t purchasing-portal:local "$PURCHASING_PATH"
    docker build -t connector-hub:local "$CONNECTOR_PATH"
    ;;
  *) echo "Usage: bash scripts/build-images.sh [--fixtures|--apps]" >&2; exit 1 ;;
esac
kind load docker-image purchasing-portal:local connector-hub:local --name "$CLUSTER_NAME"
mkdir -p "$REPO_ROOT/.local"
docker image inspect purchasing-portal:local connector-hub:local > "$REPO_ROOT/.local/images.json"
