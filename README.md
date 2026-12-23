# MacMonView

A macOS menu bar monitor for Apple Silicon, powered by the bundled `macmon` command.

## Development

Requirements: macOS 27 or later, Xcode 27 or later, Swift 6.

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift build -c release
```

For local development the app uses `/opt/homebrew/bin/macmon` when the bundled helper is absent. Install it with `brew install macmon`.

## Distribution

Release builds place the pinned arm64 upstream binary in `MacMonView.app/Contents/Helpers/macmon` and include its MIT license in `Contents/Resources`. Sign nested code before signing the application. A Developer ID Application certificate and Apple notarization credentials are required for a public DMG.
