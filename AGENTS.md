# AGENTS.md

> 本文件是 Forge 官方运维工作区模板（`forge-workspace`）的**唯一规则真相源**（Codex 与 Antigravity 原生自动加载；Claude Code 通过同目录 [CLAUDE.md](./CLAUDE.md) 内的 `@AGENTS.md` 自动引入）。

## 这个工作区是什么

本仓库是 **Forge 分布式远程构建系统** 的官方部署与运维中枢。核心开源引擎源码以 git submodule 挂载在 `forge/`（上游 `https://github.com/hangox/forge`），你的团队真实节点台账、网络拓扑、生产运维记录与端到端验收示例都在外层工作区管理：

- **冷启动入口**：如果你刚刚克隆本模板并准备部署一套全新的 Forge 集群，直接加载 **`forge-bootstrap`** Skill（对 AI 说“帮我部署 Forge”或“冷启动部署 Forge”）。
- **源码与开发边界**：改动 `forge/` 内引擎源码、Rust/Node 测试或协议文档前，请进入 `forge/` 并显式读取 `forge/AGENTS.md`（在工作区根目录启动会话时不会自动下钻加载子模块规则）。
- **私密隔离原则**：你的团队真实 IP、域名、SSH 访问方式、机器事实快照与真机排查纪实只保存在外层 `machines/` 与 `records/` 中，**绝不写入 `forge/` 子模块**。

## 目录结构

```text
forge-workspace/
├── AGENTS.md                 # 本文件（唯一规则真相源）
├── CLAUDE.md                 # Claude Code 入口壳（@AGENTS.md）
├── .claude/skills/           # 4 个本仓运维实体 Skill + 5 个子模块单跳软链
├── .agents/skills/           # 9 个单跳相对软链（Codex / Antigravity 1:1 映射）
├── machines/                 # 团队机器台账、网络拓扑与环境前置体检清单
├── records/
│   ├── verification/         # 真实部署、故障排查与发版验收纪实
│   └── todo/                 # 含机器/窗口等运维信息的待办记录
├── examples/                 # 可直接验证闭环的 Android / iOS 示范工程
└── forge/                    # Git 子模块 → https://github.com/hangox/forge.git
```

## 子模块操作

```bash
# 克隆后初始化子模块（如克隆时漏加 --recurse-submodules）
git submodule update --init --recursive

# 升级上游引擎到指定发布 Tag
cd forge && git fetch origin --tags && git checkout vX.Y.Z && cd ..
git add forge && git commit -m "chore: bump forge submodule to vX.Y.Z"
```

> `.gitmodules` 配置了 `ignore = dirty`：`forge/` 内存在未提交改动时外层 `git status` 不会提示，提交前请进 `forge/` 核对。

## 机器身份与凭据安全红线

1. **机器身份三要素**：`machines/` 与 `records/` 中的所有节点记录、命令纪实与验收报告，必须同时写明 **主机名 + IP + 角色**；严禁使用“那台 Mac”“构建机”等模糊指代。
2. **台账按需读取**：真实 SSH 路径与拓扑保存在 `machines/machine.md` 和 `machines/topology.md`，仅在执行任务时按需读取，**禁止**使用 `@` 语法全局注入 `AGENTS.md` / `CLAUDE.md`。
3. **凭据零明文原则**：Manager 管理页密码、Bootstrap Key、项目 Token（`fgp_*`）、Iroh Relay Token、镜像仓密码、TLS 私钥、签名 `.p12` 证书及 SSH 私钥**严禁提交**进 git 仓库、严禁写进命令行 `argv`（如 `curl -d '{"token":"..."}'`）或明文打印在聊天日志中。运行时须通过团队密码库/环境变量或权限 `0600` 的临时文件注入并在使用后立即清理。
4. **本机个人备忘**：仅适用于当前个人电脑的补充笔记请写入受 `.gitignore` 忽略的 `LOCAL.md`；**禁止**创建 `AGENTS.override.md`。

## 操作强路由

| 场景 | 必须先加载 Skill |
|---|---|
| 首次建仓冷启动、收集机器台账、环境体检、全链路一键引导部署 | `forge-bootstrap`（本仓） |
| 构建/拉取镜像、部署或升级 Manager / Web / Docker Runner / macOS Native Runner | `forge-deploy`（本仓） |
| 部署自建 Iroh Relay（`1.0.3`）、双网中继判定、RelayMap 与 macOS LNP 排障 | `iroh-relay-deploy`（本仓） |
| Manager `/api/*` 运维：隐藏测试构建、禁用/移除 Runner、取消任务、诊断状态 | `forge-admin`（本仓） |
| `forge/` 源码仓文档、待办、编号规范 | `forge-docs`（`forge/`） |
| Git 远端、rebase/push 安全、worktree 与大文件判定 | `forge-git`（`forge/`） |
| Rust 本地编译并发控制、单元/契约/环回测试与真实构建验收 | `forge-test`（`forge/`） |
| 排障纪律、探针合法性、测试语义审查与多 Agent 协作 | `forge-discipline`（`forge/`） |
| `manager/web` 与 `crates/forge-client/ui-app` 前端规范 | `web-design`（`forge/`） |

## 配置守卫

每次新增或修改 `AGENTS.md`、`CLAUDE.md` 或 `.claude/skills/` / `.agents/skills/` 后，必须在工作区根目录运行配置守卫，确保三端（Antigravity / Claude Code / Codex）1:1 对称、全单跳相对软链且未超出 24,000 字节上限：

```bash
node forge/scripts/check-agent-configs.ts --root .
```
