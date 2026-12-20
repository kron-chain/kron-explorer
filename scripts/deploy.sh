#!/usr/bin/env bash
set -euo pipefail

# One-click pull & deploy script for KRON Blockscout Explorer on kron-archive-1.
# Usage:
#   sudo ./scripts/deploy.sh          # pull pinned images and start/update stack
#   sudo ./scripts/deploy.sh status   # show container status & live indexing metrics

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${APP_DIR}/.env"
SECRETS_ENV="/data/blockscout/secrets/runtime.env"
COMPOSE_FILE="${APP_DIR}/docker-compose.yml"

ACTION="${1:-up}"

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "ERROR: ${ENV_FILE} not found. Copy .env.example to .env and configure PUBLIC_HOST." >&2
  exit 1
fi

if [[ ! -f "${SECRETS_ENV}" ]]; then
  echo "ERROR: ${SECRETS_ENV} not found. Run sudo ./scripts/init-server.sh first." >&2
  exit 1
fi

compose() {
  docker compose --env-file "${ENV_FILE}" --env-file "${SECRETS_ENV}" -f "${COMPOSE_FILE}" "$@"
}

case "${ACTION}" in
  up)
    compose pull
    compose up -d --remove-orphans
    compose ps
    ;;
  status)
    compose ps
    echo "--- Indexing Status ---"
    curl -fsS http://127.0.0.1:18080/api/v2/main-page/indexing-status | jq .
    echo "--- Chain Stats ---"
    curl -fsS http://127.0.0.1:18080/api/v2/stats | jq '{total_blocks, total_addresses, total_transactions, average_block_time}'
    ;;
  restart)
    compose up -d --force-recreate --remove-orphans
    compose ps
    ;;
  *)
    echo "Usage: sudo $0 [up|status|restart]" >&2
    exit 1
    ;;
esac
