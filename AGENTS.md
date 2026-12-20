# Keyboard Cleaner

Native macOS app (Swift 6, SwiftUI in AppKit windows, SwiftPM, no Xcode project). Read `README.md` first.

## Layout

- `Sources/KeyboardCleaner/InputLock.swift`: the CGEvent tap that swallows input and decodes it into `Input`. Owns cursor freezing.
- `ExitHold.swift`: the exit gesture rule (space alone for 5 s). Pure and unit tested; change its tests with it.
- `CleaningSession.swift`: phases (needsPermission, ready, cleaning, finished), wiped-key tracking, quitting.
- `App.swift`: one borderless `OverlayWindow` per screen, window level and presentation options per phase.
- `Views/`: SwiftUI. `KeyboardLayout.swift` maps virtual key codes to the drawn MacBook ANSI keyboard.

## Develop and verify

- `bash scripts/test.sh` runs the Swift Testing suite.
- `bash scripts/build-app.sh` builds `build/Keyboard Cleaner.app` and signs it with hardened runtime: ad-hoc by default, or with the identity in `CODESIGN_IDENTITY`. `APP_VERSION` sets `CFBundleShortVersionString` (default `0.0.0`). It is the only place that signs, so nothing may modify the bundle after it runs.
- On a Command Line Tools setup both scripts build against CLT's macOS 26 SDK because the macOS 27 SDK's `@State` macro plugin is not shipped with CLT, so plain `swift build` fails there. CI uses full Xcode and the default SDK.
- Engaging the lock happens on launch and needs Accessibility access for the built app, which only a human can grant. Never engage it in an unattended session: it blocks all keyboard and trackpad input until space is held.

## Release

- Repo: `MaxAnderson95/keyboard-cleaner` (personal account).
- `ci.yaml` runs the tests and builds the app bundle on `macos-26` with Xcode 26.6.
- An annotated `vMAJOR.MINOR.PATCH[-prerelease]` tag triggers `release.yaml`, which rejects lightweight tags (through the GitHub API) and non-SemVer tags, checks the signing credentials, imports the Developer ID certificate into a temporary keychain, builds with the tag's `MAJOR.MINOR.PATCH` as `APP_VERSION` and the Developer ID identity, notarizes and staples the app, verifies it with `spctl`, and publishes `KeyboardCleaner-<tag>-macos-arm64.zip` plus `SHA256SUMS` as a GitHub release with generated notes. Only tag when Max asks.
- The bundle ID is `tech.maxanderson.keyboard-cleaner`. macOS ties the Accessibility grant to the bundle ID and signature, so users of an ad-hoc build must grant Accessibility once more after upgrading to a Developer ID build; later updates keep it.

### Release signing

`release.yaml` fails before building unless these are set on the repo:

- Secret `DEVELOPER_ID_P12`: base64 of the `.p12` holding the Developer ID Application identity.
- Secret `DEVELOPER_ID_P12_PASSWORD`: the `.p12` export password.
- Secret `APP_STORE_CONNECT_API_KEY`: the raw text of the App Store Connect API `.p8` key.
- Variable `APP_STORE_CONNECT_API_KEY_ID`: the key's Key ID.
- Variable `APP_STORE_CONNECT_API_ISSUER_ID`: the Issuer ID.
