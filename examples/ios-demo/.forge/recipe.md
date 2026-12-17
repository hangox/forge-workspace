# `.forge/recipe.md` — iOS Demo 构建配方

- **模拟器快速验证（macOS Native）**：`forge run --task ios-sim-macos`
- **无签名真机归档（macOS Native）**：`forge run --task ios-device-macos`
- **iOS-on-Linux 交叉路线（需配好离线工具链镜像）**：`forge run --task ios-sim-linux` 或 `forge run --task ios-device-linux`
- **本机签名闭环**：远端只产无签名产物（`CODE_SIGNING_ALLOWED=NO`），拉回 `.xcarchive.zip` 后使用 `.forge/scripts/export-ipa.sh` 在开发机本机完成签名和 `codesign --verify`。
