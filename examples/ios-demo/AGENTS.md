# AGENTS.md

> 本文件的构建规范经同目录 `CLAUDE.md`（`@AGENTS.md`）同步加载。

- 触发远程 iOS 编译前，先阅读 [.forge/recipe.md](./.forge/recipe.md)，使用具名任务 `forge run --task <name>` 执行。
- 严禁将 `.p12` 证书、`.mobileprovision`、私钥或真实 Team ID 提交进仓库或同步到共享构建机；所有签名动作必须留在本机 `.forge/scripts/export-ipa.sh` 完成。
