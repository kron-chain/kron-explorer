#!/usr/bin/env bash
set -euo pipefail

# Pull pinned Blockscout images and manage the KRON explorer Compose stack.
# Usage:
#   sudo ./scripts/deploy.sh          # pull images and start/update stack
#   sudo ./scripts/deploy.sh status   # show container status and indexing metrics
#   sudo ./scripts/deploy.sh restart  # recreate containers after config updates

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${APP_DIR}/.env"
COMPOSE_FILE="${APP_DIR}/docker-compose.yml"

ACTION="${1:-up}"

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "ERROR: ${ENV_FILE} not found. Copy .env.example to .env and configure PUBLIC_HOST and DATA_DIR." >&2
  exit 1
fi

set -a
# shellcheck disable=SC1090
source "${ENV_FILE}"
set +a

: "${DATA_DIR:?Set DATA_DIR in .env (see .env.example)}"
if [[ "${DATA_DIR}" != /* ]]; then
  export DATA_DIR="${APP_DIR}/${DATA_DIR#./}"
fi

SECRETS_ENV="${DATA_DIR}/secrets/runtime.env"
LISTEN="${LISTEN_ADDR:-127.0.0.1:18080}"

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
    curl -fsS "http://${LISTEN}/api/v2/main-page/indexing-status" | jq .
    echo "--- Chain Stats ---"
    curl -fsS "http://${LISTEN}/api/v2/stats" | jq '{total_blocks, total_addresses, total_transactions, average_block_time}'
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
