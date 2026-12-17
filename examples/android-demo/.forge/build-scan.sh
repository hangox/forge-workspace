#!/usr/bin/env sh
# 构建扫描辅助脚本：打印远程构建耗时与产物大小摘要
set -eu

echo "=== Forge Build Scan Helper ==="
echo "Project : android-demo"
echo "Outputs :"
if [ -d ".forge/outputs" ]; then
  find .forge/outputs -type f -exec ls -lh {} +
else
  echo "（尚未存在 .forge/outputs，请先执行 forge run）"
fi
