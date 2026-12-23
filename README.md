# MacMonView

MacMonView shows live CPU and GPU temperature and utilization in the macOS menu bar. Open its popover for current readings, recent trends, and a configurable sampling interval. It runs as a menu bar utility and bundles the pinned `macmon` helper.

MacMonView is distributed under the [MIT License](LICENSE).

## Download

Get the latest release from [GitHub Releases](https://github.com/VinciJL/macmonview/releases/latest). The first release supports Apple silicon Macs running macOS 27 or later. Open the DMG and drag MacMonView into Applications.

This initial public build is ad-hoc signed and is not notarized because no Apple Developer ID certificate was available when it was built. macOS may show a first-open security warning. The app does not require disabling Gatekeeper. Future releases can be Developer ID signed and notarized when those credentials are available.

## Updates

MacMonView uses Sparkle 2 to check the public GitHub release feed automatically and provides **Check for Updates…** in its popover. Update archives are verified with Sparkle EdDSA signatures. The signing private key stays in the release maintainer's macOS Keychain and is never stored in this repository. Updates require the app to be copied into Applications and an internet connection.

## Build and test

Requirements: macOS 27 or later, Xcode 27 or later, Swift 6.

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift build -c release
VERSION=1.0.0 Scripts/package-app.sh
VERSION=1.0.0 Scripts/create-appcast.sh
```

The packaging script downloads the pinned arm64 `macmon` release and verifies its SHA-256 checksum. It embeds the upstream MIT licenses for both `macmon` and Sparkle in the application. Sparkle's update signing key is generated once by Sparkle's `generate_keys` tool and kept in the local Keychain. Never publish a private key or signing environment secrets.

## Upstream components

- [macmon](https://github.com/vladkens/macmon), pinned at v0.12.3 and bundled under its MIT license.
- [Sparkle](https://github.com/sparkle-project/Sparkle), pinned at v2.11.0 and used for secure application updates.
