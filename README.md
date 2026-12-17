<div align="center">

<img src="./assets/forge-logo.svg" alt="Forge Logo" width="80" height="80" />

# Forge Workspace

**[Forge](https://github.com/hangox/forge) 远程构建系统的官方配套部署与运维工作区模板 —— 集脱敏机器台账模板、AI 五步冷启动 Skills 与 Android/iOS 双端验收示例于一体。**

[![Core Engine](https://img.shields.io/badge/Core_Engine-forge_Submodule-2563eb?style=flat-square)](https://github.com/hangox/forge)
[![Template](https://img.shields.io/badge/GitHub-Use_this_template-16a34a?style=flat-square)](#五步快速落地流程)
[![AI Skills](https://img.shields.io/badge/Dual--Dir_Skills-9_Included-7c3aed?style=flat-square)](#skills-总览)
[![Agents](https://img.shields.io/badge/Agents-Antigravity_%7C_Claude_Code_%7C_Codex-0284c7?style=flat-square)](#目录结构)
[![License](https://img.shields.io/badge/license-Apache--2.0-475569?style=flat-square)](#开源协议)

**简体中文** | [English](./README.en.md)

</div>

---

> [!IMPORTANT]
> **寻找 Forge 核心源码或完整专题文档？**
>
> 本仓库（`forge-workspace`）是 **Forge 官方配套部署与运维工作区模板**。核心引擎源码位于主力开源仓库 **[`https://github.com/hangox/forge`](https://github.com/hangox/forge)**（以 git submodule 挂载在 `forge/`），完整架构原理、CLI 与生产运维手册请查阅 **[Forge Wiki](https://github.com/hangox/forge/wiki/Deployment-and-Workspace)**。
>
> *预览包资源路径提示：本预览包中顶部 Logo 与架构图使用相对路径 `./assets/...`；独立发布至公开 `forge-workspace` 模板仓根目录时，请映射为 `./assets/forge-logo.svg` 与 `./assets/arch-workspace-zh-{light,dark}.svg`。*

## 目录

- [系统架构与仓库分工](#系统架构与仓库分工)
- [一句话交给 AI 部署（直接复制提示词）](#一句话交给-ai-部署直接复制提示词)
- [五步快速落地流程](#五步快速落地流程)
- [脱敏台账与凭据安全边界](#脱敏台账与凭据安全边界)
- [双端端到端验收示例](#双端端到端验收示例)
- [Skills 总览](#skills-总览)
- [目录结构](#目录结构)
- [子模块维护与配置守卫](#子模块维护与配置守卫)
- [开源协议](#开源协议)

---

## 系统架构与仓库分工

将通用引擎源码与团队基础设施台账解耦，使团队能够干净地跟踪上游 Forge 新版本，同时将真实机器清单、网络拓扑、发布纪实与运维 Skills 完整沉淀在自己的私有运维仓库内。

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./assets/arch-workspace-zh-dark.svg" />
    <source media="(prefers-color-scheme: light)" srcset="./assets/arch-workspace-zh-light.svg" />
    <img src="./assets/arch-workspace-zh-light.svg" alt="Forge Workspace 与生产集群架构图 —— 外层私有运维工作区与核心源码子模块分工" width="100%" />
  </picture>
</div>

| 仓库 | 定位 | 存放内容 |
|---|---|---|
| **[`forge`](https://github.com/hangox/forge)** *（挂载于 `forge/`）* | 通用开源引擎源码仓 | `manager/`（Hono + Drizzle + SQLite + React 管理页）、`crates/`（`forge-runner`、`forge-client`、`forge-proto`、`forge-plugin-git`）、`android-studio-plugin/`、AI Agent 插件、协议 Schema、Dockerfiles、集成测试及 5 个研发 Skills。 |
| **`forge-workspace`** *（本模板 → 团队私有运维仓）* | 团队落地与运维中枢 | 团队真实 `machines/` 节点台账与网络拓扑、生产运维 Skills（`forge-bootstrap`、`forge-deploy`、`iroh-relay-deploy`、`forge-admin`）、真机验收 `records/` 与可直接跑通的 `examples/` 示例工程。 |

---

## 一句话交给 AI 部署（直接复制提示词）

基于本模板建仓并带子模块克隆后，在**仓库根目录**打开 **Antigravity**、**Claude Code** 或 **Codex**，直接复制下方任一提示词发给 AI，即可按内置向导安全完成体检、部署与 Demo 验收（全程强制**凭据零明文**，不会把密钥写入 Git）。

> [!NOTE]
> **自建 `iroh-relay` 为可选项（按需部署）**
>
> 开发机与构建机处于同一网段（P2P 直连）或可访问公网默认 Relay 时**无需自建 `iroh-relay`**；仅当办公 Wi-Fi 与构建机有线网段互相隔离、或处于纯内网离线环境时，才需要按 `iroh-relay-deploy` 部署自建中继并加入 RelayMap。

### 提示词 A：标准引导部署（推荐，单机 / 多机集群通用）

```text
请先阅读工作区根目录的 AGENTS.md 并加载 forge-bootstrap Skill，按五步冷启动向导带我完成 Forge 部署：
1. 先向我收集目标节点信息（控制面服务器、Linux Docker / 可选 macOS Native 构建机，以及开发机与构建机是否跨隔离网段而需要自建 iroh-relay），整理写入 machines/machine.md 与 machines/topology.md；
2. 逐台对目标节点做纯只读前置环境体检（Docker 版本、磁盘余量、端口与连通性），把检查结果表汇总给我确认；
3. 确认无阻塞后，按 forge-deploy 依次部署 forge-manager + forge-web 和构建节点（仅在我确实跨隔离网段或纯内网离线时，再按 iroh-relay-deploy 部署自建 iroh-relay 并登记到 RelayMap）；
4. 最后用 forge-admin 核验状态，并带我跑通 examples/android-demo（以及如接入苹果节点则跑 examples/ios-demo）端到端构建验收。
全程严格遵守凭据零明文原则，不要将密码、Token 或私钥写入任何受跟踪文件。
```

### 提示词 B：单台 Linux 主机极速试跑（先跳过自建 Relay）

```text
请读取工作区根目录的 AGENTS.md 并加载 forge-bootstrap Skill，直接在当前这台 Linux 主机上采用单机体验模式部署 Forge：先执行只读环境体检（Docker、可用磁盘、7877/7878/7979 端口）给我确认，确认无阻塞后按 forge-deploy 在本机启动 forge-manager + forge-web 与 1 台 Linux Docker Runner（暂不部署自建 iroh-relay，直接走本地直连/默认链路），然后帮我安装 CLI 并跑通 examples/android-demo 完成首次远程构建体验。
```

---

## 五步快速落地流程

### 第 1 步：基于模板建仓并带子模块克隆
在 GitHub 点击 **`Use this template`** 创建你所在团队的**私有仓库**（如 `my-team/forge-workspace`），随后使用 `--recurse-submodules` 一次性拉取完整工作区与 `forge/` 源码子模块：

```bash
git clone --recurse-submodules https://github.com/<your-team>/forge-workspace.git
cd forge-workspace

# 若克隆时漏加 --recurse-submodules，可手动补齐：
git submodule update --init --recursive
```

### 第 2 步：启动 AI `forge-bootstrap` 引导填写台账与只读体检
- 在**工作区根目录**打开 **Antigravity**、**Claude Code** 或 **Codex**，加载 **`forge-bootstrap`** Skill。
- 按交互向导填写 [machines/machine.md](./machines/machine.md)（域名、容器镜像仓、节点 SSH 路径与磁盘目录）和 [machines/topology.md](./machines/topology.md)，并对照 [machines/env-checklist.md](./machines/env-checklist.md) 执行只读前置环境体检。

### 第 3 步：部署服务端、构建节点（及按需自建 Iroh Relay）
- 按 **`forge-deploy`** Skill 构建或拉取镜像，依次部署 `forge-manager` + `forge-web`、Linux Docker Runner（含可选 iOS-on-Linux 离线镜像）以及 macOS Native Runner。
- **（可选，按需）** 仅当开发机（如办公 Wi-Fi）与构建机（如隔离有线网段）无法直连，或处于纯内网离线环境时，再按 **`iroh-relay-deploy`** Skill 部署自建 `iroh-relay`（`v1.0.3`）并在管理面登记加入 RelayMap；同网段 P2P 直连或可访问公网默认 Relay 时可直接跳过此步。

### 第 4 步：核验管理面并跑通双端示范工程
- 使用 **`forge-admin`** Skill 核验管理面登录态、Runner 在线状态与调度就绪度。
- 运行内置的 [examples/android-demo/](./examples/android-demo/README.md) 与 [examples/ios-demo/](./examples/ios-demo/README.md) 完成首次端到端远程构建、CAS 同步、实时日志与产物回传验收，确认链路健康后再接入正式业务仓库。

### 第 5 步：接入正式业务仓库与日常治理
- 参照示例工程，在业务仓库写入极简 `.forge/config.toml`、`.forge/recipe.md` 与单源 `AGENTS.md`（配合单行 `@AGENTS.md` 的 `CLAUDE.md`）。
- 日常升级、排障与发布均在本工作区根目录操作，并在调整 Agent 配置后运行 `node forge/scripts/check-agent-configs.ts --root .` 守卫一致性。

---

## 脱敏台账与凭据安全边界

本模板内置严格的运维与安全红线，确保团队可以放心地让 AI 辅助部署与排障而不泄露任何敏感信息：

- **机器身份三要素**：`machines/` 与 `records/` 中所有机器记录、命令纪实与验收报告均须写明 **主机名 + IP + 角色**，禁止使用“那台 Mac”“构建机”等模糊指代。
- **台账按需读取**：真实机器地址与 SSH 路径保存在 `machines/machine.md` 和 `machines/topology.md`，仅按需读取，禁止用 `@` 注入全局指令文件，严禁写入 `forge/` 核心源码子模块。
- **凭据零明文原则**：项目 Token、管理页密码、镜像仓凭据、TLS 私钥、签名 `.p12` 证书及 Ed25519 私钥**严禁提交**进任何受跟踪文件、命令行 `argv` 或聊天记录。实际操作时须通过团队密码库/凭据管理工具或 `0600` 临时文件安全注入并及时清理。
- **本机个人备忘**：与个人机器相关的临时笔记放入受 `.gitignore` 忽略的 `LOCAL.md`（禁止创建 `AGENTS.override.md`）。

---

## 双端端到端验收示例

[`examples/`](./examples/README.md) 目录内置脱敏的 Android 与 iOS 极简示范工程，既用于新集群验收闭环，也可直接作为业务仓库接入样板：

| 示例工程 | 目标 Runner 形态 | 核心验证内容 | 入口文档 |
|---|---|---|---|
| **`examples/android-demo`** | Linux Docker Runner | `.forge/config.toml`（`tags`、`registry` 镜像、`[[cache]]`、`[sync].exclude`、顶层 `[[hooks]]`）、浅克隆防呆脚本（`preflight.sh`）、构建扫描辅助脚本及最小 Kotlin Gradle 骨架。 | [examples/android-demo/README.md](./examples/android-demo/README.md) |
| **`examples/ios-demo`** | Linux 容器 *（iOS-on-Linux 优先）* + macOS Native *（兜底）* | 双路线具名任务（`ios-sim-linux`、`ios-device-linux`、`ios-sim-macos`、`ios-device-macos`）、12 GiB 同步上限与密钥排除、CocoaPods 自包含前置，以及远端不签 + 本机 `[tasks.export-ipa]` `client.after` 导出签名钩子模板。 | [examples/ios-demo/README.md](./examples/ios-demo/README.md) |

---

## Skills 总览

工作区在 `.claude/skills/` 与 `.agents/skills/` 下维护 **9 个双目录对称 Skills**（单跳相对软链），确保在根目录打开 Antigravity、Claude Code 或 Codex 时自动获得完全一致的运维与研发规范：

| Skill | 来源 | 核心职责 |
|---|---|---|
| `forge-bootstrap` | 本仓库实体 | 新团队冷启动向导：交互收集节点事实、执行只读环境体检，串联服务端/节点部署与示例工程验收。 |
| `forge-deploy` | 本仓库实体 | 发布与生产部署：工程铁律、Manager / Web / Linux Docker Runner / macOS Native Runner 升级、iOS-on-Linux 离线镜像准备与回滚。 |
| `iroh-relay-deploy` | 本仓库实体 | 自建 Iroh Relay（`1.0.3`）部署与排障、双网中继判定、RelayMap 热接入，以及 macOS 本地网络隐私（`EHOSTUNREACH`）排查。 |
| `forge-admin` | 本仓库实体 | 管理面 `/api/*` 运维：会话鉴权、软隐藏合成测试构建、Runner 启用/禁用/移除与 `state_change_reason` 查询、取消任务。 |
| `forge-discipline` | `forge/` 子模块 | 排障纪律、探针有效性、证据主张、共享 worktree 规则与多 Agent 协作规范。 |
| `forge-docs` | `forge/` 子模块 | 源码仓文档编号、目录索引与一条一文件 `docs/todo/` 待办规范。 |
| `forge-git` | `forge/` 子模块 | Git 远端拓扑、rebase/push 安全、worktree 生命周期与大文件/LFS 入库判定。 |
| `forge-test` | `forge/` 子模块 | Rust 本地编译并发控制、单元与契约测试、Docker 环回集成测试及真实构建验收。 |
| `web-design` | `forge/` 子模块 | `manager/web` 与 `forge-client/ui-app` 的前端设计系统规范（shadcn/ui + React）。 |

---

## 目录结构

```text
forge-workspace/
├── README.md                 # 简体中文上手指南（本文件）
├── README.en.md              # English guide
├── AGENTS.md                 # 外层工作区 AI 规则唯一真相源（<= 24,000 字节）
├── CLAUDE.md                 # Claude Code 入口壳（通过 @AGENTS.md 单源复用）
├── .gitignore                # 忽略密钥、.env、LOCAL.md 与 .forge/ 运行期产物
├── .claude/skills/           # 4 个本仓运维实体 Skill + 5 个子模块软链
├── .agents/skills/           # 9 个单跳相对软链（供 Codex 与 Antigravity 1:1 发现）
├── machines/                 # 脱敏机器清单、网络拓扑与前置检查模板
│   ├── 00-概述.md             # 入口索引
│   ├── machine.md            # 节点清单填空模板（主机名 + IP + 角色 + 路径）
│   ├── topology.md           # 网络拓扑模板
│   └── env-checklist.md      # 只读环境前置体检表
├── records/
│   ├── verification/         # 真机排查与发布验收纪实区
│   └── todo/                 # 含主机/窗口等运维信息的待办记录
├── examples/                 # Android / iOS 双端端到端验收示范工程
│   ├── android-demo/
│   └── ios-demo/
└── forge/                    # Git 子模块 → https://github.com/hangox/forge
```

---

## 子模块维护与配置守卫

```bash
# 1. 将 forge/ 子模块升级至最新上游发布版本
cd forge
git fetch origin --tags
git checkout vX.Y.Z
cd ..
git add forge && git commit -m "chore: bump forge submodule to vX.Y.Z"

# 2. 修改 AGENTS.md 或任意 Skill 后校验双目录对称性、单跳软链、YAML frontmatter 与 24KB 体积上限
node forge/scripts/check-agent-configs.ts --root .
```

> [!NOTE]
> 当 `.gitmodules` 设置 `ignore = dirty` 时，在外层工作区根目录运行 `git status` 不会提示 `forge/` 内的未提交改动。提交引擎改动前请务必进入 `forge/` 核对状态。完整的集群部署、节点接入与中继排障手册请参阅 **[Forge Wiki · 生产部署与运维工作区](https://github.com/hangox/forge/wiki/Deployment-and-Workspace)** 与 **[Wiki 首页](https://github.com/hangox/forge/wiki/Home)**。

---

## 开源协议

计划采用 **Apache License 2.0** 协议作为开源模板发布（公开仓库前请在根目录补齐正式 `LICENSE` 文件）。
