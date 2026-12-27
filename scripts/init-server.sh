#!/usr/bin/env bash
set -euo pipefail

# Idempotent host initialization for the KRON Blockscout Explorer stack.
# Generates local random database passwords and Elixir SECRET_KEY_BASE inside
# ${DATA_DIR}/secrets/runtime.env (mode 0600) without printing secret values.

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run as root (use sudo)." >&2
  exit 1
fi

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${APP_DIR}/.env"

if [[ -f "${ENV_FILE}" ]]; then
  set -a
  # shellcheck disable=SC1090
  source "${ENV_FILE}"
  set +a
fi

BASE_DIR="${DATA_DIR:-${APP_DIR}/data}"
if [[ "${BASE_DIR}" != /* ]]; then
  BASE_DIR="${APP_DIR}/${BASE_DIR#./}"
fi

SECRETS_DIR="${BASE_DIR}/secrets"
RUNTIME_ENV="${SECRETS_DIR}/runtime.env"

mkdir -p \
  "${BASE_DIR}/postgres" \
  "${BASE_DIR}/stats-postgres" \
  "${BASE_DIR}/logs" \
  "${SECRETS_DIR}"

chown -R 2000:2000 "${BASE_DIR}/postgres" "${BASE_DIR}/stats-postgres"
chmod 777 "${BASE_DIR}/logs"
chmod 700 "${SECRETS_DIR}"

if [[ ! -s "${RUNTIME_ENV}" ]]; then
  (
    umask 077
    {
      printf 'DB_PASS=%s\n' "$(openssl rand -hex 24)"
      printf 'STATS_DB_PASS=%s\n' "$(openssl rand -hex 24)"
      printf 'SECRET_KEY_BASE=%s\n' "$(openssl rand -hex 48)"
    } > "${RUNTIME_ENV}"
    chmod 600 "${RUNTIME_ENV}"
  )
  echo "Generated runtime credentials at ${RUNTIME_ENV} (0600)."
else
  echo "Runtime credentials already present at ${RUNTIME_ENV}; keeping existing values."
fi

if ! docker network inspect kron_service_net >/dev/null 2>&1; then
  echo "ERROR: Docker network 'kron_service_net' does not exist. Start kron-archive-rpc first." >&2
  exit 1
fi

echo "Blockscout directories and runtime credentials ready under ${BASE_DIR}."
