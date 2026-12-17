# 节点与基础设施台账（按需读取）

> 请在 `forge-bootstrap` 引导下或手工填写下表。所有节点记录必须写全 **主机名 + IP + 角色** 三要素；**严禁在此文件写入任何明文密码、Token 或私钥**。

## 1. 全局访问与镜像仓参数

| 参数项 | 当前值（示例占位，请替换为真实值） | 说明 |
|---|---|---|
| **Manager 外部访问域名** | `https://forge.example.com` | TLS 反代后的统一入口（用于 `FORGE_PUBLIC_URL` 与 `.forge/config.toml`） |
| **镜像来源模式** | `ghcr` / `local-build` | `ghcr` = 直接拉 `ghcr.io/hangox/*`；`local-build` = 从 `forge/` 源码本机构建 |
| **团队容器镜像仓（可选）** | `ghcr.io/hangox`（或自建私有仓） | 存放业务构建镜像（如 Android JDK/SDK 镜像）或内网转发镜像 |
| **管理面 / Runner 凭据存放处** | `<团队密码库名称 / 环境变量名>` | 例如团队 Vault 条目名，不写明文 |

## 2. 节点清单（三要素：主机名 + IP + 角色）

| 主机名 | IP 地址 | 角色 | 平台 / 系统 | SSH 访问方式（跳板 / 端口 / 用户） | 关键目录 / 备注 |
|---|---|---|---|---|---|
| `forge-ctrl-01` | `192.0.2.10` | `control-plane`（Manager + Web） | Linux x86_64 | `ssh ops@192.0.2.10` | 数据卷 `/srv/forge-data`（预留 >= 200 GB 放诊断报告） |
| `runner-linux-01` | `192.0.2.11` | `docker-runner`（Android / iOS-on-Linux） | Linux x86_64 | `ssh ops@192.0.2.11` | DooD 工作空间 `/srv/forge/ws`；tags: `["linux", "android-docker"]` |
| `runner-mac-01` | `192.0.2.21` | `macos-native-runner`（可选 Xcode） | macOS arm64 | `ssh builder@192.0.2.21` | 运行目录 `~/forge-native`；tags: `["macos", "ios-native"]` |
| `relay-bridge-01` | `192.0.2.12` | `iroh-relay`（`1.0.3` 跨网中继） | Linux / macOS | `ssh ops@192.0.2.12` | 监听 `:3340`（可选反代 HTTPS/WSS）；双网卡可达办公 Wi-Fi 与有线构建网段 |

## 3. 已上线项目与 Tags 约定

| 项目名 | 目标 Runner Tags | 缓存卷 / 宿主机预建路径 | 接入仓库示例 |
|---|---|---|---|
| `android-demo` | `["linux", "android-docker"]` | `forge-cache-android-demo`（`/srv/forge/cache/android-demo`） | [examples/android-demo](../examples/android-demo/README.md) |
| `ios-demo` | `["linux", "ios-linux"]` / `["macos", "ios-native"]` | 视选用路线配置 | [examples/ios-demo](../examples/ios-demo/README.md) |
