# Forge 端到端验收示范工程（`examples/`）

本目录提供 Android 与 iOS 两个脱敏的最小可接入示范工程，用于两项用途：

1. **新集群冷启动验收闭环**：部署完 `forge-manager`、`forge-web`、`forge-runner`（以及按需部署的 `iroh-relay`）后，先在这两个轻量工程上跑通首次同步、远程构建与产物拉取，确认链路 100% 健康再接入真实业务仓。
2. **业务仓库接入样板**：直接参考 `.forge/config.toml`、`.forge/recipe.md`、前置防呆脚本与 `AGENTS.md` 写入你的应用仓库。

| 示例工程 | 目标执行器 | 涵盖核心特性 |
|---|---|---|
| [`android-demo/`](./android-demo/README.md) | Linux Docker Runner | 顶层 `tags`、`registry` 镜像、`[[cache]]`、`[sync].exclude`、顶层 `[[hooks]]` 浅克隆防呆、`preflight.sh` 与 Gradle 构建脚本 |
| [`ios-demo/`](./ios-demo/README.md) | iOS-on-Linux（主选）+ macOS Native（兜底） | 双路线具名任务（`ios-sim-linux` / `ios-device-linux` / `ios-sim-macos` / `ios-device-macos`）、`12GiB` 同步上限与密钥排除、CocoaPods 自包含前置、远端无签名 + 本机 `[tasks.export-ipa]` `client.after` 导出签名闭环 |
