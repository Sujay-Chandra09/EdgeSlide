#!/bin/bash
set -e
cd "$(dirname "$0")"

APP="EdgeSlide.app"

# Generate the icon once
if [ ! -f AppIcon.icns ]; then
  rm -rf AppIcon.iconset && mkdir AppIcon.iconset
  swift make_icon.swift AppIcon.iconset
  iconutil -c icns AppIcon.iconset -o AppIcon.icns
  rm -rf AppIcon.iconset
fi

swift build -c release

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/EdgeSlide "$APP/Contents/MacOS/EdgeSlide"
cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>EdgeSlide</string>
    <key>CFBundleDisplayName</key><string>EdgeSlide</string>
    <key>CFBundleIdentifier</key><string>com.sujay.edgeslide</string>
    <key>CFBundleExecutable</key><string>EdgeSlide</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.2.0</string>
    <key>CFBundleVersion</key><string>2</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSHumanReadableCopyright</key><string>© 2026 EdgeSlide</string>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP"
echo "Built $APP"
