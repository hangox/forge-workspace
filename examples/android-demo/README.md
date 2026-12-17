# Android Demo（Linux Docker Runner 验收工程）

本工程是一个最小可独立编译的 Kotlin / Gradle 骨架，用于验证 Forge 集群的 **Linux Docker Runner 全链路**：源码 `SHA-256` CAS 同步 → 前置客户端钩子（`[[hooks]]`）→ 非 root 容器构建 → 缓存卷持久化 → 产物回传。

> 如需直接验证真实 Android APK 产物与差量拉包，可将 `app/build.gradle.kts` 替换为你的 Android Application 模块（将 `gradle:8.11-jdk17` 换为含 Android SDK 的镜像，并将 `artifacts` 改为 `["**/build/outputs/apk/debug/**/*.apk"]`）。

## 1. 前置准备（在 Linux Runner 宿主机执行一次）

接入含 `[[cache]]` 的工程前，必须先在所有匹配 `tags = ["linux", "android-docker"]` 的 Runner 节点预建并赋权缓存目录（或创建对应 Docker 命名卷），防止 Docker daemon 以 `root` 自动创建目录导致非 root 构建容器写入失败：

```bash
docker volume create forge-cache-android-demo
# 若使用宿主目录绑定，则确保 chown -R 1000:1000 <cache_dir>
```

## 2. 填入你的 Manager 地址与项目 Token

1. 在 Forge Web `/projects` 页面创建项目 `android-demo`，复制一次性生成的 `fgp_*` Token。
2. 修改本目录下的 `.forge/config.toml`：
   - 将 `manager_url` 改为你的控制面地址；
   - 将 `token` 替换为刚签发的 `fgp_*` Project Token。

## 3. 执行首次远程构建验收

```bash
cd examples/android-demo

# 1. 校验配置与节点匹配状态
forge status

# 2. 触发远程 Gradle 构建并拉回产物
forge run ./gradlew :app:jar --no-daemon

# 3. 核对产物已拉回 .forge/outputs/ 并打开本地观察台
ls -la .forge/outputs/
forge ui
```
