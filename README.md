# KRON Mainnet Blockscout Explorer

独立的 KRON 主网（`chainId = 89600`）Blockscout 浏览器生产部署仓库，直接拉取官方固定版本镜像（零源码 Fork），针对 `kron-archive-1`（`4C16G` + `/data` 500G 数据盘）裁剪并配齐黑金品牌主题与合约源码开源验证。

## 组件架构

| 容器 | 镜像 | 用途 |
| :--- | :--- | :--- |
| `kron-explorer-backend` | `ghcr.io/blockscout/blockscout:9.0.2` | 主网索引与 REST/WebSocket API，通过共享 Docker 网络 `kron_service_net` 直连 `kron-archive-rpc:8545/8546` |
| `kron-explorer-frontend` | `ghcr.io/blockscout/frontend:v2.3.5` | KRON 黑金主题前端（官网 Logo/Favicon 与生态页脚链接） |
| `kron-explorer-db` | `postgres:17` | 主索引库（数据落盘 `/data/blockscout/postgres`，仅容器内网访问） |
| `kron-explorer-stats` / `stats-db` | `ghcr.io/blockscout/stats:v2.20.1` + `postgres:17` | 首页统计卡片与每日图表（挂载在同端口 `/stats-api/` 下） |
| `kron-explorer-sc-verifier` | `ghcr.io/blockscout/smart-contract-verifier:v1.12.0` | Solidity / Vyper / Sourcify 合约源码验证 |
| `kron-explorer-sig-provider` | `ghcr.io/blockscout/sig-provider:v1.1.4` | 常见合约方法签名自动解码 |
| `kron-explorer-redis` | `redis:7-alpine` | 缓存（上限 `256MB` LRU） |
| `kron-explorer-proxy` | `nginx:1.27-alpine` | 仅监听 `127.0.0.1:18080`，由宿主机 Caddy 统一对外提供 `80/443` 入口 |

## 在 `kron-archive-1` 上一键部署 / 升级

```bash
cd /data/blockscout/app

# 1. 首次初始化目录与随机密码（仅在宿主机静默生成到 /data/blockscout/secrets/runtime.env）
sudo ./scripts/init-server.sh

# 2. 按需配置 .env（参考 .env.example）
# 3. 一键拉取官方镜像并启动/升级
sudo ./scripts/deploy.sh

# 4. 查看容器状态与实时索引进度
sudo ./scripts/deploy.sh status
```

## 绑定域名开启自动 HTTPS（如 `scan.kron.homes` + `rpc.kron.homes`）

1. 在 DNS 将 `scan.kron.homes` 和 `rpc.kron.homes` A 记录指向 `kron-archive-1`；
2. 更新 `/data/blockscout/app/.env`：
   ```env
   PUBLIC_PROTOCOL=https
   PUBLIC_WS_PROTOCOL=wss
   PUBLIC_HOST=scan.kron.homes
   PUBLIC_RPC_URL=https://rpc.kron.homes
   ```
3. 执行 `sudo ./scripts/deploy.sh restart` 更新前端运行时配置；
4. 在 `/etc/caddy/Caddyfile` 取消注释 `scan.kron.homes` 与 `rpc.kron.homes` 块并执行 `sudo systemctl reload caddy`。
