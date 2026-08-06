#!/bin/bash
# 编译并打包 AIUsageBar.app
set -e
cd "$(dirname "$0")"

APP="AIUsageBar.app"

# 生成图标(仅首次)
if [ ! -f AppIcon.icns ]; then
    swift gen_icon.swift icon_1024.png
    rm -rf AppIcon.iconset && mkdir AppIcon.iconset
    for sz in 16 32 128 256 512; do
        sips -z $sz $sz icon_1024.png --out "AppIcon.iconset/icon_${sz}x${sz}.png" >/dev/null
        dz=$((sz * 2))
        sips -z $dz $dz icon_1024.png --out "AppIcon.iconset/icon_${sz}x${sz}@2x.png" >/dev/null
    done
    iconutil -c icns AppIcon.iconset -o AppIcon.icns
    rm -rf AppIcon.iconset icon_1024.png
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# 通用二进制(Apple Silicon + Intel),失败则退回本机架构
BIN="$APP/Contents/MacOS/AIUsageBar"
if swiftc -O -target arm64-apple-macos11  main.swift -o /tmp/aiub_arm64 2>/dev/null && \
   swiftc -O -target x86_64-apple-macos11 main.swift -o /tmp/aiub_x86 2>/dev/null; then
    lipo -create -output "$BIN" /tmp/aiub_arm64 /tmp/aiub_x86
    rm -f /tmp/aiub_arm64 /tmp/aiub_x86
else
    echo "跨架构编译不可用,仅构建本机架构"
    swiftc -O main.swift -o "$BIN"
fi
cp AppIcon.icns "$APP/Contents/Resources/"

cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>AIUsageBar</string>
    <key>CFBundleIdentifier</key><string>com.aiusagebar.app</string>
    <key>CFBundleExecutable</key><string>AIUsageBar</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
EOF

xattr -cr "$APP"
codesign --force --sign - "$APP"
echo "构建完成: $(pwd)/$APP"
