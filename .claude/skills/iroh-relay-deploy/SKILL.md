---
name: iroh-relay-deploy
description: >-
  iroh-relay 部署与运维（forge 自建 Iroh relay，版本冻结 1.0.3）。在 Linux 节点用 docker、在 macOS 节点用原生二进制部署 relay；双网（Wi-Fi + 有线）relay 可行性判定与验证；token 与 config.toml 对齐；热接入 manager 的 RelayMap；排查“relay 起来了但客户端用不上”；以及 macOS 上 daemon 连不上局域网 relay（本地网络隐私策略 LNP/NECP 报 EHOSTUNREACH 65 但 curl 正常）。当用户说“部署 relay”“加一台 relay”“relay 连不上”“iroh relay”“中继”“双网 relay”“relay token”时使用。
---

# iroh-relay 部署与运维（版本冻结 `1.0.3`）

> 这里的 relay 指 **Iroh P2P 基础设施中继**（与构建容器使用的正向 HTTP 流量中继 `[relay]` 是两套独立机制）。所有节点地址与访问方式按需读取 [machines/machine.md](../../../machines/machine.md) 与 [machines/topology.md](../../../machines/topology.md)。

## 统领判据

Relay 是两个无法直接打通的节点之间的会合点，不做业务调度也不存文件。架构红线判据只有一句：

> **拔掉任意一台 Relay，系统是“退化变慢”还是“直接垮掉”？**

“只是慢（或退化到其他 Relay / 直连）”才是正确架构；任何写死单一地址或强依赖覆盖网（Tailscale/ZeroTier）的做法都违反架构红线。

---

## 一、五条通用铁律

1. **形态按平台强制选择：Linux → Docker；macOS → 原生二进制**：
   macOS 上的 Docker Desktop / OrbStack 运行在 Linux VM + NAT 后方，会搅乱内核对多网卡源地址的选择，**严禁**在 macOS 上用 Docker 跑双网 `iroh-relay`。
2. **Token 写进 `config.toml`（权限 `600`），绝不写进 plist，且 plist 中不得设置空 `IROH_RELAY_ACCESS_TOKEN` 环境变量**：
   `/Library/LaunchDaemons/*.plist` 全局可读（`644`），塞入环境变量等于泄露共享密钥；更致命的是，`iroh-relay` 源码检测到 `IROH_RELAY_ACCESS_TOKEN` 环境变量存在（哪怕为空串）就会整体覆盖清空 `config.toml` 里的 `shared_token`，导致静默认证失败。
3. **`/ping` 返回 200 只是必要条件**：
   `/ping` 仅证明 HTTP 服务活着；Relay 真正可用还必须：**Token 一致** + **已登记进 Manager RelayMap** + **Runner 已重启拉取新列表**。
4. **先稳态运行并验证自启，再接入 Manager RelayMap**：
   不要把刚手工拉起、无重启自启保证的临时进程放进线上 RelayMap。
5. **探针必须同时输出原始事实与结论**：
   对比进程真实 `environ`（`ps eww -p $PID`）与 Token 指纹，避免“读错了机器或 shell 变量却得出正常结论”。

---

## 二、目标 A：Linux Docker 部署形态

使用 `forge/deploy/iroh-relay/` 目录（或拉取 `ghcr.io/hangox/forge-iroh-relay:1.0.3`）：

```bash
cd forge/deploy/iroh-relay
cp config.example.toml config.toml
chmod 600 config.toml
# 在 config.toml 或 .env（0600）中配置相同的共享 access token（勿进 git）
docker compose up -d
curl -fsS -o /dev/null -w '/ping=%{http_code}\n' http://127.0.0.1:3340/ping
```

---

## 三、目标 B：macOS 原生二进制部署形态

前提：macOS 节点已安装 Rust `1.91+`（与 `forge/rust-toolchain.toml` 对齐）。

```bash
mkdir -p ~/iroh-relay && cd ~/iroh-relay
cargo install iroh-relay --version 1.0.3 --locked --features server --root ~/iroh-relay

cat > ~/iroh-relay/config.toml <<'EOF'
enable_relay = true
access.shared_token = ["<替换为共享 relay token>"]
enable_quic_addr_discovery = false

[limits.client.rx]
bytes_per_second = 268435456
max_burst_bytes = 536870912

enable_metrics = true
EOF
chmod 600 ~/iroh-relay/config.toml
```

### System 域 LaunchDaemon（零登录自启）

创建 `~/iroh-relay/com.forge.iroh-relay.plist`（**不设 `IROH_RELAY_ACCESS_TOKEN` env**，指定普通 `UserName`）：

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.forge.iroh-relay</string>
  <key>UserName</key><string><运行用户名></string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/zsh</string><string>-lc</string>
    <string>export RUST_LOG="iroh_relay=info"; exec /Users/<user>/iroh-relay/bin/iroh-relay --dev --config-path /Users/<user>/iroh-relay/config.toml</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
</dict>
</plist>
```

安装与校验：

```bash
plutil -lint ~/iroh-relay/com.forge.iroh-relay.plist
sudo install -o root -g wheel -m 644 ~/iroh-relay/com.forge.iroh-relay.plist /Library/LaunchDaemons/
sudo launchctl bootstrap system /Library/LaunchDaemons/com.forge.iroh-relay.plist
ps eww -p $(pgrep -f 'iroh-relay --dev' | head -1) | tr ' ' '\n' | grep -E '^IROH_RELAY_ACCESS_TOKEN=' || echo "✅ config.toml token 未被环境变量覆盖"
```

---

## 四、双网卡桥接与接入 Manager RelayMap

### 1. 双网（Wi-Fi + 有线）桥接可行性判定

当办公 Wi-Fi 网段与有线构建网段互不直通时，可将 `iroh-relay` 部署在一台同时接入办公网和有线网的双网卡节点上：
- 从 Wi-Fi 开发机执行 `curl -fsS http://<relay-wifi-ip>:3340/ping` 返回 `200`；
- 从有线 Runner 执行 `curl -fsS http://<relay-wired-ip>:3340/ping` 返回 `200`。

### 2. 热接入 Manager RelayMap（免重启 Manager）

Manager 的 `relays` 表是运行时单一真相源（`FORGE_IROH_RELAY_URLS` 仅在数据库首次为空时作种子）。新 Relay 稳态运行后，在管理台 `/relays` 页面或通过 `forge-admin` 调 API 登记（双网卡节点需将两个网段的 URL 都登记进去）：

```bash
POST /api/relays   {"url": "http://<relay-ip>:3340"}
```

**重要提示**：`forge-runner` 只在进程启动时拉取一次 `network-parameters` 构建本地 RelayMap，因此**新增或下线 Relay 后必须滚动重启 Runner**（遵从 `forge-deploy` 铁律一，先确认无活跃任务），客户端则会在每次构建时热拿到最新列表。

删除旧 Relay 时 `DELETE /api/relays/:id` 若遇 `409 RELAY_IN_USE`，先核对占用清单确认是否仍有在线/离线 Runner 挂着该地址，确认可清理后再重启相关 Runner 或使用 `?force=true`。

---

## 五、macOS 专有：本地网络隐私（LNP / `EHOSTUNREACH` / `os error 65`）排查

macOS 15+ 上常见“终端里 `curl http://<lan-relay>:3340/ping` 返回 200，但后台 `forge` daemon 或非 root LaunchDaemon 连局域网 Relay / Runner 报 `No route to host (os error 65)`”：

- 运行 `forge debug network` 诊断直连与 Relay 可达性，区分是 LNP 本地网络权限拦截还是路由不通；
- 确认二进制内嵌了 `__info_plist` 且通过固定签名标识（见发布 CI `codesign --identifier`），在 **系统设置 → 隐私与安全性 → 本地网络** 放行对应应用或二进制，且升级二进制时尽量保持安装路径不变、用 `mv` 替换而非换路径或 `cp` 破坏签名。
