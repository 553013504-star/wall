#!/bin/bash
set -e
cd "$(dirname "$0")"
APP="$HOME/Applications/WallTV.app"
swiftc -O WallTV.swift -o WallTV
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/Info.plist"
cp WallTV "$APP/Contents/MacOS/WallTV"
cp mug.png "$APP/Contents/Resources/mug.png"
cp mug-white.png "$APP/Contents/Resources/mug-white.png"
for f in lamp0-on.png lamp0-off.png lamp1-on.png lamp1-off.png; do cp $f "$APP/Contents/Resources/$f"; done
codesign --force --deep --sign - "$APP"
killall WallTV 2>/dev/null || true
sleep 0.4
open "$APP"
echo "已安装并启动：$APP"
