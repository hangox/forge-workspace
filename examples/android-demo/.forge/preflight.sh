#!/usr/bin/env sh
# 浅克隆与工作树健康前置防呆脚本（由 [[hooks]] client.before 触发）
set -eu

if [ -f ".git/shallow" ] || [ "$(git rev-parse --is-shallow-repository 2>/dev/null || echo false)" = "true" ]; then
  echo "✕ 检测到当前仓库为浅克隆（shallow clone），依赖完整 Git 历史的构建步骤可能失败。" >&2
  echo "  建议执行 git fetch --unshallow 后再发起远程构建。" >&2
  exit 1
fi

echo "✓ preflight 检查通过（工作树未处于浅克隆截断状态）"
