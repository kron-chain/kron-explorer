# KRON Blockscout Explorer

Docker Compose stack for the KRON Mainnet (`chainId = 89600`) Blockscout explorer at [`https://scan.kron.homes`](https://scan.kron.homes). It runs pinned upstream Blockscout container images with KRON branding and self-hosted Solidity, Vyper, and Sourcify contract verification.

## Services

| Service | Image | Role |
| --- | --- | --- |
| `backend` | `ghcr.io/blockscout/blockscout:9.0.2` | Chain indexer, REST API, and WebSocket API |
| `frontend` | `ghcr.io/blockscout/frontend:v2.3.5` | Explorer web UI with KRON assets and dark theme |
| `stats` / `stats-db` | `ghcr.io/blockscout/stats:v2.20.1`, `postgres:17` | Summary counters and daily charts under `/stats-api/` |
| `smart-contract-verifier` | `ghcr.io/blockscout/smart-contract-verifier:v1.12.0` | Solidity, Vyper, and Sourcify source verification |
| `sig-provider` | `ghcr.io/blockscout/sig-provider:v1.1.4` | ABI method signature lookup |
| `db` | `postgres:17` | Primary Blockscout index database |
| `redis-db` | `redis:7-alpine` | In-memory cache (256 MB LRU cap) |
| `explorer-proxy` | `nginx:1.27-alpine` | Reverse proxy binding `${LISTEN_ADDR}` (`127.0.0.1:18080` by default) |

## Prerequisites

- Docker Engine with Compose v2 (`docker compose`).
- A `kron-geth` archive node with `debug` and `trace` RPC namespaces enabled, reachable on the external Docker network `kron_service_net` as `kron-archive-rpc:8545` (HTTP) and `kron-archive-rpc:8546` (WS). If your node uses a different address, update `ETHEREUM_JSONRPC_*` in `envs/backend.env`.

## Setup

```bash
cp .env.example .env
# Edit PUBLIC_PROTOCOL, PUBLIC_WS_PROTOCOL, PUBLIC_HOST, PUBLIC_RPC_URL, DATA_DIR, and LISTEN_ADDR

# Create data directories and generate isolated database/Elixir secrets under ${DATA_DIR}/secrets/runtime.env
sudo ./scripts/init-server.sh

# Pull images and start all services
sudo ./scripts/deploy.sh

# Check container health and indexing progress
sudo ./scripts/deploy.sh status
```

Terminate TLS in an upstream reverse proxy forwarding to `LISTEN_ADDR`. After changing `.env`, run `sudo ./scripts/deploy.sh restart` to recreate containers with the updated values.

## Contract Verification

Foundry verifies contracts against the public Blockscout API endpoint `https://scan.kron.homes/api/`:

```bash
forge verify-contract \
  --chain 89600 \
  --verifier blockscout \
  --verifier-url https://scan.kron.homes/api/ \
  <CONTRACT_ADDRESS> \
  src/MyContract.sol:MyContract
```

## License

MIT. See [`LICENSE`](LICENSE).
