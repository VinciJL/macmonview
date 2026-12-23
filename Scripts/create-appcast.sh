#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${VERSION:-1.0.2}"
BUILD_DIR="$ROOT_DIR/.build/package"
ARCHIVE="$BUILD_DIR/MacMonView-$VERSION-arm64.zip"
SPARKLE_BIN="$ROOT_DIR/.build/artifacts/sparkle/Sparkle/bin"

if [[ ! -f "$ARCHIVE" ]]; then
  echo "Missing update archive: $ARCHIVE" >&2
  exit 1
fi

SIGNATURE="$("$SPARKLE_BIN/sign_update" -p "$ARCHIVE")"
LENGTH="$(stat -f '%z' "$ARCHIVE")"
PUBLISHED="$(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S +0000')"

python3 - "$VERSION" "$SIGNATURE" "$LENGTH" "$PUBLISHED" > "$BUILD_DIR/appcast.xml" <<'PY'
import html
import sys

version, signature, length, published = sys.argv[1:]
url = f"https://github.com/VinciJL/macmonview/releases/download/v{version}/MacMonView-{version}-arm64.zip"
print(f'''<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>MacMonView Updates</title>
    <link>https://github.com/VinciJL/macmonview</link>
    <description>MacMonView stable releases</description>
    <language>en</language>
    <item>
      <title>MacMonView {html.escape(version)}</title>
      <sparkle:version>{html.escape(version)}</sparkle:version>
      <sparkle:shortVersionString>{html.escape(version)}</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>27.0</sparkle:minimumSystemVersion>
      <sparkle:hardwareRequirements>arm64</sparkle:hardwareRequirements>
      <pubDate>{html.escape(published)}</pubDate>
      <description><![CDATA[<ul><li>New MacMonView application icon</li><li>CPU and GPU power readings in watts</li><li>Choose which metrics appear in the menu bar</li></ul>]]></description>
      <enclosure url="{html.escape(url, quote=True)}" sparkle:edSignature="{html.escape(signature, quote=True)}" length="{html.escape(length, quote=True)}" type="application/octet-stream" />
    </item>
  </channel>
</rss>''')
PY

"$SPARKLE_BIN/sign_update" "$BUILD_DIR/appcast.xml" --disable-signing-warning
"$SPARKLE_BIN/sign_update" --verify "$BUILD_DIR/appcast.xml"
echo "Created signed $BUILD_DIR/appcast.xml for v$VERSION"
