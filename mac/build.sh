#!/bin/bash
# Builds Mewsic.app and a Mewsic.dmg to install it.
# Needs a Mac with Xcode's command line tools. GitHub runs this automatically
# on its own Macs (see .github/workflows/mac-app.yml), so you don't have to.
set -euo pipefail
cd "$(dirname "$0")/.."

OUT=build
APP="$OUT/Mewsic.app"
rm -rf "$OUT"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# 1. Compile the Swift code for both Apple Silicon and Intel Macs, then join them
for arch in arm64 x86_64; do
  swiftc -O -target "$arch-apple-macos14.2" -o "$OUT/Mewsic-$arch" mac/Sources/*.swift
done
lipo -create -output "$APP/Contents/MacOS/Mewsic" "$OUT/Mewsic-arm64" "$OUT/Mewsic-x86_64"

# 2. Add the app's settings and the visualizer page
cp mac/Info.plist "$APP/Contents/"
cp index.html "$APP/Contents/Resources/"

# 3. Make the app icon in every size macOS wants
ICONSET="$OUT/AppIcon.iconset"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s mac/icon.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) mac/icon.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# 4. Sign it locally (free). Without a paid Apple account, macOS will ask the
#    person to confirm the first time they open it.
codesign --force --sign - "$APP"

# 5. Package it as a disk image with a shortcut to Applications
STAGE="$OUT/dmg"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname Mewsic -srcfolder "$STAGE" -ov -format UDZO "$OUT/Mewsic.dmg"

echo "Built $OUT/Mewsic.dmg"
