# iOS Demo（iOS-on-Linux 主选 + macOS Native 兜底双路线示例）

本工程展示如何在 Forge 中以**“远端无签名构建 + 本机钥匙串签名导出”**安全闭环构建 iOS 应用，绝对不把团队 `.p12` 证书或 `.mobileprovision` 上传到共享构建机。

## 1. 两条构建路线与具名任务

| 任务名 | 目标 Runner Tags | 典型场景 | 核心安全策略 |
|---|---|---|---|
| `ios-sim-linux` | `["linux", "ios-linux"]` | Linux 算力池构建 x86_64 模拟器包 | 离线容器（`network = "none"`），自动排除密钥文件 |
| `ios-device-linux` | `["linux", "ios-linux"]` | Linux 算力池构建 arm64 无签名归档 | `CODE_SIGNING_ALLOWED=NO`，输出 `.xcarchive.zip` |
| `ios-sim-macos` | `["macos", "ios-native"]` | macOS 原生构建模拟器 `.app` | `ditto` 打包单文件归档拉回，本机直接 `simctl install` |
| `ios-device-macos` | `["macos", "ios-native"]` | macOS 原生兜底构建无签名 `.xcarchive` | 前置执行 CocoaPods 自包含检查 |
| `export-ipa` | 本机 `client.after` 钩子 | 从拉回的无签名 `.xcarchive` 本机签出 `.ipa` | 仅读取开发机本机 macOS Keychain，并执行 `codesign --verify` |

## 2. 使用步骤

1. 在 Forge Web `/projects` 创建项目 `ios-demo`，将 `fgp_*` Token 与 Manager URL 写入 `.forge/config.toml`。
2. 如走 macOS Native 路线，确认已有 `runner-mac-01` 在线并带有 `["macos", "ios-native"]` 标签；如走 iOS-on-Linux 路线，将 `[images.ios-linux].image` 替换为你团队的离线 iOS 交叉构建镜像。
3. 执行构建与本机导出：

```bash
cd examples/ios-demo

# 路线 A：在 macOS Native Runner 构建无签名模拟器包
forge run --task ios-sim-macos

# 路线 B：在 macOS Native 或 Linux 容器构建无签名真机 .xcarchive，再本机签名导出 IPA
forge run --task ios-device-macos
# 对已有远端产物的 job 执行本机导出签名（示例）
sh .forge/scripts/export-ipa.sh --dry-run
```
