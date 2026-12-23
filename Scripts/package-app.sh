#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${VERSION:-0.1.1}"
BUILD_DIR="$ROOT_DIR/.build/package"
APP="$BUILD_DIR/MacMonView.app"
ARCHIVE="$BUILD_DIR/macmon-v0.12.3-aarch64-apple-darwin.tar.gz"
URL="https://github.com/vladkens/macmon/releases/download/v0.12.3/macmon-v0.12.3-aarch64-apple-darwin.tar.gz"
EXPECTED_SHA="257eb11b388e0c94a62c70951c38cb083b81290deec6ebc3ea4aa103bd1ea94c"

mkdir -p "$BUILD_DIR"
curl -fsSL "$URL" -o "$ARCHIVE"
echo "$EXPECTED_SHA  $ARCHIVE" | shasum -a 256 -c -
DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}" swift build --package-path "$ROOT_DIR" -c release
BIN_PATH="$(DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}" swift build --package-path "$ROOT_DIR" -c release --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Helpers" "$APP/Contents/Resources"
cp "$BIN_PATH/MacMonView" "$APP/Contents/MacOS/MacMonView"
tar -xOzf "$ARCHIVE" macmon > "$APP/Contents/Helpers/macmon"
tar -xOzf "$ARCHIVE" LICENSE > "$APP/Contents/Resources/macmon-LICENSE.txt"
chmod 755 "$APP/Contents/MacOS/MacMonView" "$APP/Contents/Helpers/macmon"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>MacMonView</string>
<key>CFBundleIdentifier</key><string>com.vincijl.MacMonView</string>
<key>CFBundleName</key><string>MacMonView</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>LSMinimumSystemVersion</key><string>27.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST

codesign --force --sign - --options runtime "$APP/Contents/Helpers/macmon"
codesign --force --sign - --options runtime "$APP"
codesign --verify --deep --strict "$APP"

mkdir -p "$BUILD_DIR/dmg-root"
rm -rf "$BUILD_DIR/dmg-root/MacMonView.app"
cp -R "$APP" "$BUILD_DIR/dmg-root/MacMonView.app"
rm -f "$BUILD_DIR/dmg-root/Applications"
ln -s /Applications "$BUILD_DIR/dmg-root/Applications"
hdiutil create -volname "MacMonView $VERSION" -srcfolder "$BUILD_DIR/dmg-root" -ov -format UDZO "$BUILD_DIR/MacMonView-$VERSION-arm64.dmg"
echo "Created $BUILD_DIR/MacMonView-$VERSION-arm64.dmg (ad hoc signed, not notarized)"
