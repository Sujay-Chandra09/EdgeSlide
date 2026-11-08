#!/bin/bash
set -e
cd "$(dirname "$0")"

APP="EdgeSlide.app"
swift build -c release

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/EdgeSlide "$APP/Contents/MacOS/EdgeSlide"

cat > "$APP/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>EdgeSlide</string>
    <key>CFBundleDisplayName</key><string>EdgeSlide</string>
    <key>CFBundleIdentifier</key><string>com.sujay.edgeslide</string>
    <key>CFBundleExecutable</key><string>EdgeSlide</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

# Ad-hoc sign so macOS will run it locally
codesign --force --deep --sign - "$APP"
echo "Built $APP"
