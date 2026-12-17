# 网络拓扑模板（按需读取）

> 描述开发机网段、构建机网段、控制面与 Iroh Relay 的真实连通关系。若团队存在 **办公 Wi-Fi 网段与有线构建网段隔离** 的情况，务必标出同时可达两侧网段的双网节点作为 `iroh-relay` 部署位置。

## 逻辑拓扑示例

```mermaid
flowchart LR
  Dev["开发机 (Wi-Fi / 办公网)<br/>forge-client / IDE"]
  Ctrl["控制面 forge-ctrl-01 (192.0.2.10)<br/>forge-web :80/443 → forge-manager :7878"]
  Relay["双网中继 relay-bridge-01 (192.0.2.12)<br/>iroh-relay 1.0.3 (:3340)"]
  RunnerL["Linux Runner runner-linux-01 (192.0.2.11)<br/>forge-runner :7979 (DooD)"]
  RunnerM["macOS Runner runner-mac-01 (192.0.2.21)<br/>forge-runner (macos-native)"]

  Dev -. "控制面 HTTPS (/v1/*)" .-> Ctrl
  RunnerL -. "控制面注册 & 心跳" .-> Ctrl
  RunnerM -. "控制面注册 & 心跳" .-> Ctrl

  Dev <-- "同网段 P2P QUIC 直连" --> RunnerL
  Dev <-- "跨网隔离时经 Relay 桥接" --> Relay
  Relay <-- "有线网段高速转发" --> RunnerL
  Relay <-- "有线网段高速转发" --> RunnerM
```

## 网段与可达性矩阵（请按真实环境填写）

| 源网段 / 节点 | 到控制面 (`https://forge.example.com`) | 到 Runner 直连 | 到 Iroh Relay (`:3340`) | 说明 |
|---|---|---|---|---|
| 办公 Wi-Fi 开发机 | 可达 | 隔离 / 直连（二选一写实） | 可达 | — |
| 有线开发机 | 可达 | 可达（同网 P2P） | 可达 | — |
| 构建网段（Runner 集群） | 可达 | 互通 | 可达 | 含 `runner-linux-01`、`runner-mac-01` |

## SSH 跳板与运维路由（请替换为真实配置）

- 控制面 `forge-ctrl-01`：直连或通过跳板机 `ssh -J <bastion> <user>@<ip>`
- Linux 构建池 `runner-linux-*`：直连或通过跳板机访问
- macOS 构建机 `runner-mac-*`：确保允许 SSH 且如需部署 LaunchDaemon 具备交互式 `sudo` 权限
