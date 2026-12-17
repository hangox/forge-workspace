# 前置环境只读体检清单（`env-checklist`）

在任何节点执行部署变更前，**先执行以下纯只读命令**，将实际返回填写到体检报告中，确认无版本兼容陷阱或磁盘缺口。

## 1. 控制面节点（`forge-ctrl-01`）

| 检查项 | 只读命令 | 通过标准与避坑提示 |
|---|---|---|
| Docker 版本 | `docker --version` | 推荐 `>= 20.10.10`（可用默认 `node:22-bookworm-slim`）；若 **`< 20.10.10`**，构建 `manager` 必须传 `--build-arg NODE_BASE=node:22-alpine` 规避 seccomp `clone3` abort |
| Docker Compose | `docker compose version` | 支持 `docker compose` v2 语法 |
| 数据盘余量 | `df -h /srv/forge-data`（或 Docker 卷所在盘） | 若开启诊断报告上传（`FORGE_REPORTS_DIR`），建议至少预留 `>= 50 GB`（生产稳态最高配额 200 GB） |
| 端口占用 | `ss -tulpn \| grep -E ':(80\|443\|7877\|7878)\b'`（或 `lsof`） | 目标映射端口未被占用 |

## 2. Linux Docker Runner 节点（`runner-linux-*`）

| 检查项 | 只读命令 | 通过标准与避坑提示 |
|---|---|---|
| Docker Engine 与权限 | `docker version && id` | 守护进程正常响应；执行容器操作的用户或 root 可访问 `/var/run/docker.sock` |
| 工作空间大盘 | `df -h /srv/forge` | 建议 `>= 100 GB` 可用空间（用于 CAS 只读池、按开发机隔离的 workspace 与缓存） |
| 目录属主与路径一致 | `ls -ld /srv/forge /srv/forge/ws /srv/forge/cache` | 宿主机路径与容器内 `/srv/forge` 完全一致；属主与容器 UID（默认 `1000:1000`）一致 |
| 端口与连通性 | `curl -fsS -o /dev/null -w '%{http_code}\n' <manager_url>/healthz` | 控制面 `/healthz` 返回 `200`；本机 `7979` 端口未被占用 |

## 3. Iroh Relay 节点（`relay-bridge-01`）

| 检查项 | 只读命令 | 通过标准与避坑提示 |
|---|---|---|
| 网卡与双网可达性 | `ip -4 addr`（Linux）或 `ifconfig`（macOS） | 若用于桥接办公 Wi-Fi 与有线网段，必须确认客户端与 Runner 两侧均能访问该节点的 `:3340` |
| 端口占用 | `ss -tulpn \| grep ':3340\b'` | `:3340`（HTTP/WS）及对应 UDP/STUN 端口未被占用 |
| macOS 平台特殊前提 | `rustc --version && cargo --version` | macOS 上 Relay **严禁跑在 Docker Desktop / OrbStack VM 中**，须用 Rust `1.91+` 编译原生二进制 |

## 4. macOS Native Runner 节点（`runner-mac-*`，可选）

| 检查项 | 只读命令 | 通过标准与避坑提示 |
|---|---|---|
| Xcode & 命令行工具 | `xcodebuild -version && xcode-select -p` | 已安装对应版本 Xcode 并同意许可协议 |
| Rust 工具链（如本地编） | `cargo --version` | `1.91+`（如直接从 GitHub Release 下载签名产物则无需本机编译） |
| 磁盘与权限 | `df -h ~` | 建议 `>= 100 GB` 空余；确认安装 `LaunchDaemon` 时的非 root `UserName` 与日志路径 |
