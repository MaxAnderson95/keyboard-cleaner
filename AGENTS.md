# Keyboard Cleaner

Native macOS app (Swift 6, SwiftUI in AppKit windows, SwiftPM, no Xcode project). Read `README.md` first.

## Layout

- `Sources/KeyboardCleaner/InputLock.swift`: the CGEvent tap that swallows input and decodes it into `Input`. Owns cursor freezing.
- `ExitHold.swift`: the exit gesture rule (space alone for 5 s). Pure and unit tested; change its tests with it.
- `CleaningSession.swift`: phases (needsPermission, ready, cleaning, finished), wiped-key tracking, releasing the lock after a finished clean.
- `Updater.swift`: Sparkle's standard updater. Sparkle never shows a scheduled update itself; it waits as `pendingVersion` (gentle reminders).
- `App.swift`: one borderless `OverlayWindow` per screen, window level and presentation options per phase, and quitting. When a finished clean unlocks with an update pending, it restores normal presentation, orders the overlays out, shows Sparkle's alert, and quits when the update session ends or Sparkle relaunches the app to install. Sparkle's relaunch after an install sets `RelaunchedForUpdate` in user defaults (`updaterWillRelaunchApplication`), and the next launch clears it and quits before locking input.
- `Views/`: SwiftUI. `KeyboardLayout.swift` maps virtual key codes to the drawn MacBook ANSI keyboard. The permission card shows the installed version and Check for Updates, the only update UI; automatic installs are the checkbox in Sparkle's own alert.
- `site/`: the static site at `https://keyboard-cleaner.maxanderson.tech`, deployed by `.github/workflows/pages.yaml`. `/` is a placeholder; `/updates/macos/appcast.xml` is added at deploy time from the latest release.

## Contracts

Changing these strands every installed copy on its current version, because each copy polls this feed and verifies updates against this key:

- `SUFeedURL` `https://keyboard-cleaner.maxanderson.tech/updates/macos/appcast.xml` and `SUPublicEDKey` in `scripts/build-app.sh`. The private half is the `SPARKLE_ED_PRIVATE_KEY` secret, shared by all of Max's Mac apps.

Never let an update prompt appear while input is locked or during the farewell: Sparkle's alert only appears from the permission card or after the lock is released.

## Develop and verify

- `bash scripts/test.sh` runs the Swift Testing suite.
- `bash scripts/build-app.sh` builds `build/Keyboard Cleaner.app` and signs it with hardened runtime: ad-hoc by default, or with the identity in `CODESIGN_IDENTITY`. `APP_VERSION` sets `CFBundleShortVersionString` (default `0.0.0`), and `CFBundleVersion` is the UTC build time as `YYYYMMDDHHMMSS`, which Sparkle compares, so it must keep increasing. It is the only place that signs, so nothing may modify the bundle after it runs.
- `bash scripts/build-dmg.sh <app> <out.dmg>` packages an already-built app as the release's disk image, so local builds and releases share one layout. It does not sign or notarize the image.
- The build embeds `Sparkle.framework` in `Contents/Frameworks` without its XPC services, which only sandboxed apps use, adds the `@executable_path/../Frameworks` rpath, and signs Sparkle's `Autoupdate` and `Updater.app`, then the framework, then the app. Do not sign with `--deep`.
- On a Command Line Tools setup both scripts build against CLT's macOS 26 SDK because the macOS 27 SDK's `@State` macro plugin is not shipped with CLT, so plain `swift build` fails there. CI uses full Xcode and the default SDK.
- Engaging the lock happens on launch and needs Accessibility access for the built app, which only a human can grant. Never engage it in an unattended session: it blocks all keyboard and trackpad input until space is held.

## Release

- Repo: `MaxAnderson95/keyboard-cleaner` (personal account).
- `ci.yaml` runs the tests, builds the app bundle, and builds and checks the disk image on `macos-26` with Xcode 26.6.
- An annotated `vMAJOR.MINOR.PATCH[-prerelease]` tag triggers `release.yaml`, which rejects lightweight tags (through the GitHub API) and non-SemVer tags, checks the signing credentials, imports the Developer ID certificate into a temporary keychain, builds with the tag's `MAJOR.MINOR.PATCH` as `APP_VERSION` and the Developer ID identity, and then, in this order: notarizes and staples the app and verifies it with `spctl`; builds the disk image with `scripts/build-dmg.sh`; signs the image (`codesign --timestamp`, no hardened runtime option); notarizes and staples it and verifies it with `spctl -t open` (`Notarized Developer ID`); mounts it read-only to check the layout and run `codesign --deep --strict` and `spctl` on the app inside; and signs the stapled image with Sparkle's `sign_update` (from the Swift package's artifacts, so it matches the linked Sparkle; after stapling, because stapling changes the file). It publishes `KeyboardCleaner-<tag>-macos-arm64.dmg` plus `SHA256SUMS` as a GitHub release with generated notes. No zip is published. Prereleases build the same image. Only tag when Max asks.
- The disk image is the install and update contract: an APFS volume named `Keyboard Cleaner`, lzfse-compressed and read-only (`hdiutil -fs APFS -format ULFO`), unencrypted, holding exactly the signed, notarized and stapled `Keyboard Cleaner.app` and an `Applications` symlink to `/Applications` at its root, with no background, `.DS_Store` layout, hidden files or license agreement. Drag-to-install helpers and Sparkle rely on that shape. The image itself is Developer ID signed, notarized and stapled, so the app passes Gatekeeper offline whether it runs from the image or a copy.
- For a stable release it also renders the generated notes to HTML through GitHub's markdown API, writes `appcast.xml` with `scripts/appcast.sh` (its enclosure is the disk image), attaches it to the release, and runs `gh workflow run pages.yaml --ref main` to publish it. Prereleases never reach the feed. `pages.yaml` runs only on `main` (pushes to `site/` or the workflow, and that dispatch), because GitHub Pages only serves deployments from `main`: a deployment from a tag reports success while the site keeps the last `main` deployment. It republishes `site/` with the latest release's appcast. The repository's `github-pages` environment allows deployments from `main` only, and its custom domain is `keyboard-cleaner.maxanderson.tech`.
- The bundle ID is `tech.maxanderson.keyboard-cleaner`. macOS ties the Accessibility grant to the bundle ID and signature, so users of an ad-hoc build must grant Accessibility once more after upgrading to a Developer ID build; later updates keep it.

### Release signing

`release.yaml` fails before building unless these are set on the repo:

- Secret `DEVELOPER_ID_P12`: base64 of the `.p12` holding the Developer ID Application identity.
- Secret `DEVELOPER_ID_P12_PASSWORD`: the `.p12` export password.
- Secret `APP_STORE_CONNECT_API_KEY`: the raw text of the App Store Connect API `.p8` key.
- Variable `APP_STORE_CONNECT_API_KEY_ID`: the key's Key ID.
- Variable `APP_STORE_CONNECT_API_ISSUER_ID`: the Issuer ID.
- Secret `SPARKLE_ED_PRIVATE_KEY`: the Sparkle EdDSA private key, as exported by `generate_keys -x`.
