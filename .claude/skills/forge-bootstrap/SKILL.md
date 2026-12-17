---
name: forge-bootstrap
description: >-
  Forge 官方工作区模板的新团队冷启动向导。交互收集节点信息并写入 machines/，执行只读前置环境体检，按顺序编排 forge-deploy、forge-admin（及仅跨隔离网段/离线内网时按需调用 iroh-relay-deploy）完成控制面（Manager/Web）、构建节点（Linux Docker / macOS Native）部署，并引导跑通 examples/android-demo 与 examples/ios-demo 完成端到端验收闭环。当用户说“帮我部署 Forge”“冷启动部署”“初始化 Forge 集群”“按 workspace 搭一套 Forge”“bootstrap”时使用。
---

# Forge 集群冷启动向导（`forge-bootstrap`）

> 本 Skill 是你克隆 `hangox/forge-workspace` 后的**第一入口**。它会带你或团队从一台空白机器起步，在不泄露任何密钥、不跳过关键检查的前提下，把整套 Forge 集群搭起来并跑通第一次远程构建。

## 统领原则

1. **先只读体检，再动手部署**：绝不跳过前置环境检查（尤其是 Docker 版本 `< 20.10.10` 的 `clone3` 风险、磁盘余量与端口占用）。
2. **凭据零明文原则**：Bootstrap Key、管理页密码、项目 `fgp_*` Token、Iroh Relay Token 与 SSH 私钥**绝不写入** `machines/`、`records/`、命令行参数（`argv`）或聊天记录。需要持久化配置时写入权限 `0600` 的 `.env` / `runner.toml` / `config.toml`（且确认已受 `.gitignore` 忽略）。
3. **三要素台账**：每次在 `machines/` 或 `records/` 记录节点，必须同时写明 **主机名 + IP + 角色**。
4. **先跑通内置 Demo，再接入业务仓**：只有用 `examples/android-demo`（以及可选 `examples/ios-demo`）完成端到端构建与产物回传闭环，才算集群就绪。

---

## 五步冷启动工作流

### 第 1 步：确认规模与收集节点信息（写入 `machines/`）

先向用户提问确认以下信息（若单机体验，所有服务端与 Runner 可共用同一台 Linux 主机）：

1. **部署形态**：单机快速体验 / 多机生产集群（Manager + Linux Docker Runner + 可选 macOS Native Runner；以及是否因网段隔离或纯内网离线需要按需自建 Iroh Relay）。
2. **镜像来源模式**：
   - `ghcr`（推荐）：直接拉取 `ghcr.io/hangox/forge-manager`、`forge-web`、`forge-runner`、`forge-iroh-relay` 预构建镜像。
   - `local-build`：从本工作区 `forge/` 子模块源码本地 `docker build` / `cargo build`。
3. **控制面访问地址**：团队客户端与构建机访问 Manager 的外部 URL（例如 `https://forge.example.com` 或内网 `http://<ctrl-ip>:7877`）。
4. **是否需要自建 Iroh Relay（按需可选）**：若开发机与构建机处于同一可达网段（P2P 直连）或允许使用默认公网 Relay，可直接跳过自建中继；仅当办公 Wi-Fi 与有线构建网段隔离不通，或处于纯内网离线环境时，才需规划至少一台双网卡/可达节点部署 `iroh-relay`（`1.0.3`）。
5. **各节点访问参数**（逐台收集 **主机名 + IP + 角色 + SSH 访问方式 + 磁盘大盘目录**）。

收集完毕后，引导更新：
- [machines/machine.md](../../../machines/machine.md)（写入全局变量与节点三要素表格）
- [machines/topology.md](../../../machines/topology.md)（标明办公 Wi-Fi 与有线构建网段是否隔离、是否需要双网卡 Relay 桥接）

### 第 2 步：逐节点执行纯只读前置体检

对照 [machines/env-checklist.md](../../../machines/env-checklist.md) 对每台目标机器执行只读命令，输出一份紧凑的**环境体检结果表**给用户确认：

- **控制面节点**：核查 `docker --version`（如 `< 20.10.10`，记下构建 `manager` 时必须切 `NODE_BASE=node:22-alpine`）、`docker compose version`、数据盘剩余空间（推荐 >= 50 GB）与 `80/443/7877/7878` 端口空闲情况。
- **Linux Docker Runner 节点**：核查 `docker version`、`/srv/forge` 所在大盘余量（推荐 >= 100 GB）、到控制面 `/healthz` 连通性与 `7979` 端口空闲情况。
- **Iroh Relay 节点（仅在需自建中继时检查）**：核查网卡可达性（如跨网桥接需办公侧与有线侧均可达 `:3340`）；若部署在 macOS 上，确认具备 Rust `1.91+`（禁止跑在 Docker Desktop / OrbStack VM 中）。
- **macOS Native Runner 节点（可选）**：核查 `xcodebuild -version`、`xcode-select -p`、`cargo --version` 与磁盘余量。

如发现阻塞项（如磁盘不足、端口冲突、Docker 权限缺失），先提示用户解决后再进入第 3 步。

### 第 3 步：按顺序部署服务端、构建机（与按需自建 Iroh Relay）

**严格按此顺序逐层上线，每上一层立即验收该层的 `/healthz` 或 `/ping`：**

1. **部署控制面（`forge-manager` + `forge-web`）** → 加载并遵循 `forge-deploy` Skill「目标 A」：
   - 生成随机高强度 `FORGE_BOOTSTRAP_KEY` 与管理页登录密码（妥善存进用户密码库或 `0600` `.env`）。
   - 必须正确设置 `FORGE_PUBLIC_URL`（否则 `/install.sh` 与 `/install.ps1` 安装脚本内会留空占位符）。
   - 如走 `local-build` 模式自行构建 `manager/Dockerfile`：
     - 若未提前打包 CLI 分发种子，**必须**在构建前保留空目录 `forge/manager/client-releases/` 且**不要**设置 `FORGE_CLIENT_RELEASES_DIR`（CLI 分发功能回 503，其余控制面正常）；
     - 若需开启 CLI 一键安装，先将对应版本 CLI 产物与 `manifest.json` 放入 `forge/manager/client-releases/`，并在运行时设置 `FORGE_CLIENT_RELEASES_DIR=/app/client-releases-seed`。
   - 用 `curl -fsS <FORGE_PUBLIC_URL>/healthz` 与 `curl -fsS <FORGE_PUBLIC_URL>/install.sh | head -n 5` 验证控制面与静态反代均通畅。

2. **（可选，按需）部署自建 Iroh Relay（`1.0.3`）** → 若确认同网段 P2P 直连或可使用公网默认 Relay，**直接跳过此步**；仅在跨隔离网段或纯内网离线环境下需要桥接时，再加载并遵循 `iroh-relay-deploy` Skill：
   - 按平台形态部署（Linux 用 `forge/deploy/iroh-relay/` Docker Compose；macOS 用原生二进制 + `LaunchDaemon`）。
   - 校验 `/ping` 返回 `200`，通过管理面（`POST /api/relays` 或 Web `/relays` 页面）将 Relay URL 登记进集群 RelayMap（双网卡节点登记两个可达 URL）。

3. **部署执行节点（Runners）** → 加载并遵循 `forge-deploy` Skill「目标 B / 目标 C」：
   - **Linux Docker Runner**：使用 `forge/deploy/runner/`，先在宿主机创建并赋权 `/srv/forge/ws` 与 `/srv/forge/cache`（`chown -R 1000:1000 /srv/forge`），严格保证宿主机路径与容器内 `/srv/forge` 一致，写好 `0600` 的 `runner.toml`（含合理的 `tags` 如 `["linux", "android-docker"]`），启动后确认节点注册成功且状态为 `active`。
   - **macOS Native Runner（可选）**：安装 `forge-runner`（下载 Release 或 `cargo build --release --bin forge-runner`），确认 `~/forge-native/runner.toml` 配有 `[logs]` 轮转与 `[native]` 开关，配置系统域 `LaunchDaemon`（注意 PATH 显式写入 `ProgramArguments`）。

### 第 4 步：核验管理面并跑通 Demo 端到端闭环

1. **安装本机 CLI**：
   - 若控制面已配好 CLI 分发种子：`curl -fsSL <FORGE_PUBLIC_URL>/install.sh | sh`
   - 若暂未配发种子（例如纯 `local-build` 体验）：从 GitHub Releases 下载对应平台 `forge` 二进制或在本机执行 `cargo build --manifest-path forge/Cargo.toml --release --bin forge`，将 `forge` 放入 `$PATH`（macOS 用户确保已做 ad-hoc 签名并放到固定路径以便 LNP 授权记住）。
2. **用 `forge-admin` Skill 核验集群就绪**：登录管理台确认在线 Runner 列表、`tags` 均为绿色（若部署了自建 Relay，也核对 Relay 状态）。
3. **在管理台创建首个测试项目并跑通 `examples/android-demo`**：
   - 在 Web `/projects` 创建项目 `android-demo`（复制一次性的 `fgp_*` Project Token）。
   - 按 [examples/android-demo/README.md](../../../examples/android-demo/README.md) 预建宿主机缓存卷或目录、填入 `manager_url` 与 `token`，运行：
     ```bash
     cd examples/android-demo
     forge status
     forge run ./gradlew :app:assembleDebug --no-daemon
     ```
   - 验证点：实时日志正常输出、构建 `succeeded`、产物自动拉回 `.forge/outputs/`、可打开 `forge ui` 观察完整五阶段耗时与同步清单。
4. **（如已接入 macOS / iOS-on-Linux Runner）跑通 `examples/ios-demo`**：
   - 参照 [examples/ios-demo/README.md](../../../examples/ios-demo/README.md) 验证远端无签名编译 + 本机导出验证闭环。
5. **归档首份验收纪实**：将实际部署机器（主机名 + IP + 角色）、镜像版本与 Demo 构建 Job ID 记入 `records/verification/01-YYYY-MM-DD-冷启动验收纪实.md` 并更新 `records/verification/00-概述.md`。

### 第 5 步：接入正式业务仓库

参照 `examples/android-demo/` 或 `examples/ios-demo/` 的接入样板：
- 在业务仓库根目录写入 `.forge/config.toml`、`.forge/recipe.md`、单源 `AGENTS.md`（与单行 `@AGENTS.md` 的 `CLAUDE.md`）；
- 为业务项目的 `[[cache]]` 在所有匹配标签的 Linux Runner 宿主机预先创建并赋权缓存目录；
- 如需升级上游 Forge 版本，在 `forge/` 执行 `git fetch origin --tags && git checkout vX.Y.Z` 并走 `forge-deploy` 完成滚动升级。
