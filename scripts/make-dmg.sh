#!/bin/bash
# 用系统自带的 hdiutil 生成 DMG。
# electron-builder 的 dmg 目标需要联网下载额外组件，网络受限时会失败；
# 这里直接打包 release/mac-arm64 下已签名好的 app，离线可用。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Amadeus Pet"
APP_PATH="$ROOT/release/mac-arm64/$APP_NAME.app"
VERSION="$(node -p "require('$ROOT/package.json').version")"
ARCH="$(node -p "process.arch")"

if [ ! -d "$APP_PATH" ]; then
  echo "找不到 $APP_PATH，请先运行 electron-builder --dir" >&2
  exit 1
fi

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

# 保持 .app 原样拷贝，符号链接用于拖拽安装
cp -R "$APP_PATH" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

VOL_NAME="$APP_NAME"
OUT="$ROOT/release/Amadeus-Pet-$VERSION-$ARCH.dmg"
TMP_DMG="$ROOT/release/Amadeus-Pet-$VERSION-$ARCH.tmp.dmg"

rm -f "$OUT" "$TMP_DMG"
hdiutil create \
  -volname "$VOL_NAME" \
  -srcfolder "$STAGE" \
  -fs HFS+ \
  -format UDRW \
  -ov "$TMP_DMG" >/dev/null

# 压缩成只读 DMG
hdiutil convert "$TMP_DMG" -format UDZO -imagekey zlib-level=9 -ov -o "$OUT" >/dev/null
rm -f "$TMP_DMG"

echo "已生成 $OUT"
du -h "$OUT"
