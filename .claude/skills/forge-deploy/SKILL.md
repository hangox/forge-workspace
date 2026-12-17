---
name: forge-deploy
description: >-
  forge 发布与生产部署。构建或拉取镜像、部署/升级 forge-manager、forge-web、Linux Docker Runner、macOS Native Runner，以及执行 SQLite WAL 在线备份、Drizzle 迁移检查、语义归一化机器 diff、回滚与生效排查。当用户说“发布”“发版”“部署”“升级”“换镜像”“升级 runner”“回滚”“看看线上是什么版本”时使用。
---

# forge 生产部署与升级规范

**这份 runbook 的每一条规则都源自真实生产事故。** 部署这类分布式系统最常见的失败形态是：**做错了，但容器照常跑、心跳照常亮、管理页也在线，直到用户构建时才暴露。** 因此，全部动作围绕同一原则：**把“做错了但什么都不响”变成当场可见的检查。**

> 动手前先按需读取 [machines/machine.md](../../../machines/machine.md) 获取目标节点的 **主机名 + IP + 角色 + SSH 路径**；严禁将真实凭据写入本仓库或命令行参数。

---

## 一、六条通用部署铁律（所有目标适用）

### 铁律一：动任何 Runner 之前，先查 Manager 侧有没有活跃 Job

**节点本地的 `pgrep` / `docker ps` 不能替代这一步。** 处于 `syncing` 阶段的构建在 Runner 宿主机上还没有拉起构建容器，只有 Manager 数据库能看见。

```bash
# 在控制面节点（forge-manager 容器内置 better-sqlite3，按只读方式查询两张任务表）
docker exec forge-manager node -e '
const D=require("better-sqlite3");const d=new D("/data/forge.db",{readonly:true});
const RID="<runner_id>";
for(const t of ["jobs","native_jobs"])
  console.log(t, JSON.stringify(d.prepare("select status,count(*) c from "+t+" group by status").all()));
const T=["succeeded","failed","canceled","cancelled","expired"];
for(const t of ["jobs","native_jobs"])
  console.log(t+" 活跃:", JSON.stringify(
    d.prepare("select id,status from "+t+" where runner_id=? and status not in (?,?,?,?,?)").all(RID,...T)));'
```

- 通过 `forge-admin` 先将目标 Runner 设为 `disabled` 阻止新任务落入，再在动手前一刻贴近重查一次确认活跃 Job 为空。

### 铁律二：机器 Diff（重建容器时导出新旧参数比对，且 Mount 必须语义归一化）

重建或升级任何容器时，不要靠肉眼核对命令清单，用 `docker inspect` 导出旧容器的运行参数、网络别名、日志驱动、挂载点与新容器比对。

**重要细节**：Docker 可能会重新排序 `HostConfig.Binds` / `Mounts` 数组。比较挂载点时，只比对 `Type/Source/Destination/Mode/RW/Propagation` 等语义字段组成的**排序后集合**，避免因数组顺序不同产生误报；同时严格核对 `NetworkMode`、`RestartPolicy`、`LogConfig` 与容器网络别名。

### 铁律三：校验点放在“还能无损放弃”的位置

下载镜像（`docker pull`）、验证构建产物 SHA-256、校验 `plutil -lint`、`docker build` 全部放在**停止旧进程之前**。一旦校验失败直接中止，零影响。

### 铁律四：旧容器/旧版本改名保留，不直接删除

- Docker 容器升级先 `docker stop <name> && docker rename <name> <name>-rollback-<old_ver>`，再起新容器；确认新版本健康跑通后再清理历史回滚容器。
- 回滚容器不能替代数据库备份（因为数据卷是同一份）。

### 铁律五：探针必须打印“原始事实 + 结论”

探活命令必须打印真实 HTTP 状态码、版本号、进程 PID、路径或实际返回 JSON，禁止只打印“✅ 正常”而掩盖空输出或假绿灯。

### 铁律六：上线成功不等于验收结束

容器跑起来后，必须触发至少一次真实（或 Demo）构建，确认完整 `sync → build → artifact pull` 链路并触发了本次改动所涉及的路径。

---

## 二、部署前数据库与迁移硬检查（Manager 专用）

### 1. 检查 Drizzle 迁移时间戳 `when`（而非只看文件名）

Drizzle SQLite 迁移运行时仅比较 `__drizzle_migrations.created_at` 与 `meta/_journal.json` 中的 **`folderMillis` (`when`)**（严格小于 `<` 才执行）。如果两条开发分支基于同一基线新增了相同 `when` 的迁移文件，后合入的那条会被**静默跳过**！

升级前务必核对 `forge/manager/drizzle/meta/_journal.json` 中每条记录的 `when` 单调严格递增，且新迁移的 `when` 大于线上库最新 `created_at`：

```bash
docker exec forge-manager node -e '
const D=require("better-sqlite3");const d=new D("/data/forge.db",{readonly:true});
console.log(d.prepare("select id,hash,created_at from __drizzle_migrations order by created_at desc limit 5").all());'
```

### 2. SQLite WAL 模式下禁止直接 `cp forge.db` 备份

Manager 生产库运行在 WAL 模式（存在 `forge.db-wal` 未刷盘事务）。直接 `cp` 会拿到半截损坏副本而文件大小看似正常！只要本次升级包含 `manager/drizzle/` 变更，必须使用 `better-sqlite3` 的在线一致备份 API（`readonly: true`）：

```bash
JS='const D=require("better-sqlite3");
const db=new D("/data/forge.db",{readonly:true});
const dst="/data/forge.db.pre-upgrade-"+new Date().toISOString().slice(0,10);
db.backup(dst)
  .then(()=>{console.log("backup ok -> "+dst); process.exit(0);})
  .catch((e)=>{console.error("BACKUP FAILED",e); process.exit(1);});'
JB64=$(printf '%s' "$JS" | base64 | tr -d '\n')
echo "$JB64" | base64 -d | docker exec -i forge-manager node
```

备份完成后，必须用只读查询打开该备份文件查一条已知记录（`SELECT count(*) FROM projects`）确认备份真实可用。

---

## 三、目标 A：部署 / 升级控制面（`forge-manager` + `forge-web`）

### 1. 镜像获取（双轨任选其一）

- **轨道 A（GHCR 预构建镜像，推荐）**：
  ```bash
  docker pull ghcr.io/hangox/forge-manager:${FORGE_VERSION:-latest}
  docker pull ghcr.io/hangox/forge-web:${FORGE_VERSION:-latest}
  ```
- **轨道 B（从 `forge/` 子模块本地源码构建）**：
  1. 先查目标机 Docker 版本 `docker --version`：
     - **Docker `>= 20.10.10`**：直接默认 `NODE_BASE=node:22-bookworm-slim`。
     - **Docker `< 20.10.10`**（如老版 19.03）：**必须**传 `--build-arg NODE_BASE=node:22-alpine` 规避 glibc 2.34+ `clone3` 被旧 seccomp 拦截 abort（同时 `node:22-bullseye-slim` 因 glibc 2.31 缺少 `GLIBC_2.33` 会无法加载 `better-sqlite3`，不要选 bullseye）。
  2. 处理 `manager/client-releases` 构建上下文：
     `forge/manager/Dockerfile` 包含 `COPY client-releases /app/client-releases-seed`。若本次本地自建暂不分发 CLI 种子，先创建空目录 `mkdir -p forge/manager/client-releases` 再构建，并在运行时**不要**设置 `FORGE_CLIENT_RELEASES_DIR`（CLI 分发端会明确回 503，其余管理与调度功能不受影响）；若要启用 CLI 分发，先将完整 `manifest.json` + 各平台 `.gz` 放入 `forge/manager/client-releases/` 并设置 `FORGE_CLIENT_RELEASES_DIR=/app/client-releases-seed`。
  3. 构建 `forge-web`（先安装 `manager/` 依赖再编 `manager/web/`，因为 `tsconfig` 通过 `@schema` 引用 `../schema` 里的 `zod`）：
     ```bash
     (cd forge/manager && npm ci)
     (cd forge/manager/web && npm ci && npm run build)
     rm -rf forge/manager/web-server/dist && cp -r forge/manager/web/dist forge/manager/web-server/dist
     docker build -f forge/manager/Dockerfile -t forge-manager:local forge/manager
     docker build -f forge/manager/web-server/Dockerfile -t forge-web:local forge/manager/web-server
     ```

### 2. 启动与关键环境变量核对

使用 `forge/manager/docker-compose.yml`（或生产同款 `docker run`）：

- `FORGE_BOOTSTRAP_KEY`：高强度随机密钥，与 Runner 配置一致（严禁使用默认弱口令）。
- `FORGE_PUBLIC_URL`：**必填**（如 `https://forge.example.com`）。未设置时 `/install.sh` 与 `/install.ps1` 将无法替换地址占位符，导致客户端安装失败。
- `FORGE_DB_PATH=/data/forge.db` 与 `FORGE_REPORTS_DIR=/data/reports`：确保持久卷 `/data` 挂载到大容量宿主机目录（诊断报告稳态可占 200 GB）。
- `FORGE_PROTOCOL_COMPATIBILITY`：初次上线保持 `observe`，待所有在线 Runner 心跳显示 `protocol=compatible` 且跑过真实构建后再切 `enforce`。
- 控制面不改动前端时，**不需要重建 `forge-web` 容器**；如需更新前端，保留原容器网络别名与反代配置。

### 3. 验收

```bash
curl -fsS "${FORGE_PUBLIC_URL}/healthz"
curl -fsS "${FORGE_PUBLIC_URL}/install.sh" | grep -E "FORGE_MANAGER_URL|https?://" | head -n 5
```

---

## 四、目标 B：部署 / 升级 Linux Docker Runner

生产编排模板位于 `forge/deploy/runner/`（见 `Dockerfile`、`runner.example.toml`、`docker-compose.yml`）。

### 关键铁律

1. **DooD 路径同构**：宿主机挂载路径必须与容器内工作空间路径完全一致（默认 `/srv/forge:/srv/forge`）。
2. **缓存与目录属主预建**：容器构建默认以非 root UID `1000:1000` 运行（在项目 `.forge/config.toml` 中设置 `user = "1000:1000"`），`runner.toml` 中对应设置 `workspace_uid = 1000`、`workspace_gid = 1000`。接入任何含 `[[cache]]` 的工程前，必须在宿主机提前建好并 `chown -R 1000:1000` 对应缓存路径，防止 Docker daemon 自动建出 `root` 属主目录导致 Gradle / 构建写入失败。
3. **日志所有权**：Docker Runner 模式下**不要**在 `runner.toml` 配置 `[logs]` 段！由 `docker-compose.yml` 的 `logging: json-file (max-size: 50m, max-file: 3)` 接管轮转，保持 `docker logs forge-runner` 正常可读。
4. **宿主机资源遥测**：运行 `forge/scripts/probe-host-cpu-visibility.sh` 与 `probe-host-memory-visibility.sh` 实测容器是否真实读到宿主机压力后，再在 `runner.toml` 写入 `[telemetry]` `cpu_scope = "execution-host"` / `memory_scope = "execution-host"`。

### 部署与升级

```bash
# 在目标 Linux Runner 节点执行
sudo mkdir -p /srv/forge/ws /srv/forge/cache
sudo chown -R 1000:1000 /srv/forge

# 准备 runner.toml（权限 0600，填好 manager.url、bootstrap_key、http_url、tags）
chmod 600 runner.toml

# 启动（或滚动升级前先按铁律一 disable + 查无活跃 job 后重拉镜像重建）
docker compose pull && docker compose up -d
curl -fsS http://127.0.0.1:7979/healthz
```

---

## 五、目标 C：部署 / 升级 macOS Native Runner

macOS 原生 Runner 用于承接本地 Xcode 模拟器与真机签名/无签名构建（参考 `forge/crates/forge-runner/deploy-macos-native/` 与可选伴随应用 `forge/macos-runner-admin/`）。

### 三条 macOS 专属避坑铁律

1. **换二进制必须使用 `mv`，严禁 `cp` 原地覆盖**：
   macOS arm64 的 ad-hoc 代码签名绑定到磁盘 inode。用 `cp` 覆盖正在或曾经存在的文件会导致签名校验失败，内核在 `exec` 时直接静默发送 `SIGKILL`（退出码 `137` 且无任何报错日志）。正确做法：先校验新二进制（`./forge-runner.new --version && codesign --verify ./forge-runner.new`），再用 `mv -f ./forge-runner.new ~/forge-native/bin/forge-runner` 原子替换 inode。
2. **System 域 LaunchDaemon + 显式焊死 PATH**：
   使用 `/Library/LaunchDaemons/com.forge.native-runner.plist`（配合非 root `UserName=<builder_user>`）实现开机零登录自启，勿用 LaunchAgent。在 `ProgramArguments` 中用 `/bin/zsh -lc 'export PATH="..."; exec ...'` 显式包含 `xcodebuild`、Homebrew、Ruby/CocoaPods（`pod`）路径，避免服务进程找不到 `pod` 导致能力报告缺失。
3. **自持日志轮转**：
   LaunchDaemon 只打开日志文件描述符而不做轮转，macOS Native Runner **必须**在 `runner.toml` 中显式配置 `[logs]` 段（`file = "/Users/<user>/forge-native/runner.log"`、`max_bytes = "128MiB"`、`backups = 5`）。

### 启停与校验

```bash
plutil -lint ~/forge-native/com.forge.native-runner.plist
sudo install -o root -g wheel -m 644 ~/forge-native/com.forge.native-runner.plist /Library/LaunchDaemons/
sudo launchctl bootstrap system /Library/LaunchDaemons/com.forge.native-runner.plist
sudo launchctl print system/com.forge.native-runner | grep -E "state|last exit"
```
