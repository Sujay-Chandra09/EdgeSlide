#!/bin/bash
set -e
cd "$(dirname "$0")"

VERSION="${1:-0.2.0}"
APP="EdgeSlide.app"

# Build the normal app bundle first (icon, Info.plist, native binary)
./build_app.sh >/dev/null

# Try to build both architectures separately and merge them
if swift build -c release --triple arm64-apple-macosx13.0 \
   && swift build -c release --triple x86_64-apple-macosx13.0; then
  lipo -create \
    .build/arm64-apple-macosx/release/EdgeSlide \
    .build/x86_64-apple-macosx/release/EdgeSlide \
    -output "$APP/Contents/MacOS/EdgeSlide"
  echo "Universal build"
else
  echo "Universal build failed, using native build only ($(uname -m))"
fi

codesign --force --deep --sign - "$APP"

ZIP="EdgeSlide-$VERSION.zip"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
echo "Architectures in app: $(lipo -archs "$APP/Contents/MacOS/EdgeSlide")"
echo "Created $ZIP"
