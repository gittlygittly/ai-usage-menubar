#!/bin/bash
# 编译并打包 AIUsageBar.app
set -e
cd "$(dirname "$0")"
SRC="$(pwd)"

APP="AIUsageBar.app"
VERSION="1.1.1"

# 生成图标(仅首次;想换设计就先删掉 AppIcon.icns,可选 variant 1/2/3)
if [ ! -f AppIcon.icns ]; then
    swift gen_icon.swift icon_1024.png "${ICON_VARIANT:-1}"
    rm -rf AppIcon.iconset && mkdir AppIcon.iconset
    for sz in 16 32 128 256 512; do
        sips -z $sz $sz icon_1024.png --out "AppIcon.iconset/icon_${sz}x${sz}.png" >/dev/null
        dz=$((sz * 2))
        sips -z $dz $dz icon_1024.png --out "AppIcon.iconset/icon_${sz}x${sz}@2x.png" >/dev/null
    done
    iconutil -c icns AppIcon.iconset -o AppIcon.icns
    rm -rf AppIcon.iconset icon_1024.png
fi

# 在临时目录组装并签名:项目若位于 iCloud 同步目录(桌面/文稿),
# 同步服务会不断给 bundle 加 com.apple.FinderInfo,导致 codesign 失败。
BUILD="$(mktemp -d)"
trap 'rm -rf "$BUILD"' EXIT
STAGE="$BUILD/$APP"
mkdir -p "$STAGE/Contents/MacOS" "$STAGE/Contents/Resources"

# 通用二进制(Apple Silicon + Intel),交叉编译不可用时退回本机架构
BIN="$STAGE/Contents/MacOS/AIUsageBar"
if swiftc -O -target arm64-apple-macos11  main.swift -o "$BUILD/arm64" 2>/dev/null && \
   swiftc -O -target x86_64-apple-macos11 main.swift -o "$BUILD/x86_64" 2>/dev/null; then
    lipo -create -output "$BIN" "$BUILD/arm64" "$BUILD/x86_64"
else
    echo "跨架构编译不可用,仅构建本机架构"
    swiftc -O main.swift -o "$BIN"
fi
cp AppIcon.icns "$STAGE/Contents/Resources/"

cat > "$STAGE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>AIUsageBar</string>
    <key>CFBundleIdentifier</key><string>com.aiusagebar.app</string>
    <key>CFBundleExecutable</key><string>AIUsageBar</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
EOF

# arm64 二进制必须至少有 ad-hoc 签名,否则 Apple Silicon 上会被系统直接终止
xattr -cr "$STAGE"
codesign --force --sign - "$STAGE"
codesign --verify --strict "$STAGE"

# 发布包直接从临时目录打,避免带上同步属性
ditto -c -k --sequesterRsrc --keepParent "$STAGE" "$SRC/AIUsageBar-v$VERSION.zip"

rm -rf "$SRC/$APP"
ditto "$STAGE" "$SRC/$APP"

echo "构建完成: $SRC/$APP"
echo "发布包:   $SRC/AIUsageBar-v$VERSION.zip"
