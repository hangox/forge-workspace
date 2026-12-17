#!/usr/bin/env sh
# CocoaPods 自包含前置检查：
# 严禁依赖远端容器在线拉取 Pod 源码，若工程含 Podfile，必须已随仓准备好 Pods/Manifest.lock。
set -eu

if [ -f "Podfile" ]; then
  if [ ! -f "Pods/Manifest.lock" ]; then
    echo "✕ 检测到 Podfile 但缺少 Pods/Manifest.lock：请在本地先执行 pod install 并确保 Pods 自包含同步。" >&2
    exit 1
  fi
  echo "✓ CocoaPods 自包含校验通过（Pods/Manifest.lock 已就绪）"
else
  echo "✓ 当前示例工程未使用 Podfile，跳过 CocoaPods 检查"
fi
