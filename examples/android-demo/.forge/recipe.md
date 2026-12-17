# `.forge/recipe.md` — Android Demo 构建配方

- **默认远程构建命令**：`forge run gradle :app:jar --no-daemon`（若项目已内置 `./gradlew` wrapper，优先用 `./gradlew :app:jar --no-daemon`）
- **真实 Android 模块参考命令**：`forge run ./gradlew :app:assembleDebug --no-daemon`
- **本地前置条件**：已在目标 Linux Runner 创建 `forge-cache-android-demo` 卷（`1000:1000` 可写）；`.forge/config.toml` 已填入有效 `manager_url` 与 `token`。
- **排障入口**：提交失败先看 `.forge/preflight.sh` 退出码；远端异常执行 `forge report` 并查看 `forge ui`。
