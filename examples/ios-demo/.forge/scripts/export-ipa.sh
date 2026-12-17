#!/usr/bin/env sh
# 本机 macOS 导出与签名验证脚本（仅在开发者本机执行，签名私钥绝不上传远端）
set -eu

DRY_RUN="${1:-}"
ARCHIVE_ZIP="${FORGE_OUTPUT_ARCHIVE:-.forge/outputs/build/ios-device/ForgeIosDemo.xcarchive.zip}"
EXPORT_OPTS="${FORGE_EXPORT_OPTIONS:-ExportOptions.plist}"
OUT_DIR=".forge/outputs/ipa"

if [ "$DRY_RUN" = "--dry-run" ]; then
  echo "=== export-ipa dry-run ==="
  echo "Archive zip   : $ARCHIVE_ZIP"
  echo "ExportOptions : $EXPORT_OPTS (可从 ExportOptions.plist.example 复制并填入你的 Team ID)"
  echo "Output dir    : $OUT_DIR"
  exit 0
fi

if [ "$(uname -s)" != "Darwin" ]; then
  echo "✕ 本机 IPA 签名导出只能在 macOS 上执行。" >&2
  exit 1
fi

if [ ! -f "$ARCHIVE_ZIP" ]; then
  echo "✕ 未找到远端拉回的无签名归档：$ARCHIVE_ZIP" >&2
  exit 1
fi

if [ ! -f "$EXPORT_OPTS" ]; then
  echo "✕ 缺少 $EXPORT_OPTS，请先复制 ExportOptions.plist.example 并填入你自己的 teamID。" >&2
  exit 1
fi

WORK_TMP="$(mktemp -d)"
trap 'rm -rf "$WORK_TMP"' EXIT

ditto -x -k "$ARCHIVE_ZIP" "$WORK_TMP"
ARCHIVE_PATH="$(find "$WORK_TMP" -maxdepth 2 -name '*.xcarchive' | head -n 1)"
if [ -z "$ARCHIVE_PATH" ]; then
  echo "✕ 解压后未找到 .xcarchive 目录" >&2
  exit 1
fi

mkdir -p "$OUT_DIR"
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportOptionsPlist "$EXPORT_OPTS" \
  -exportPath "$OUT_DIR" \
  -allowProvisioningUpdates

APP_IN_IPA_TMP="$WORK_TMP/verify"
IPA_FILE="$(find "$OUT_DIR" -maxdepth 1 -name '*.ipa' | head -n 1)"
if [ -n "$IPA_FILE" ]; then
  mkdir -p "$APP_IN_IPA_TMP"
  unzip -q "$IPA_FILE" -d "$APP_IN_IPA_TMP"
  APP_BUNDLE="$(find "$APP_IN_IPA_TMP/Payload" -maxdepth 1 -name '*.app' | head -n 1)"
  if [ -n "$APP_BUNDLE" ]; then
    codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"
    echo "✓ 本机签名并验签通过：$IPA_FILE"
  fi
fi
