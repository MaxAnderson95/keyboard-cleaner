<div align="center">

<img src="assets/png/icon-256.png" alt="Keyboard Cleaner" width="120" height="120">

# Keyboard Cleaner

**Wipe down your MacBook's keyboard and trackpad without typing, clicking, or swiping anything.**

</div>

<img src="assets/screenshots/cleaning.png" alt="Keyboard Cleaner locked over the desktop, with the wiped keys highlighted on an on-screen MacBook keyboard and a prompt to hold space for 5 seconds to finish">

Keyboard Cleaner covers every screen with a dimmed, see-through overlay and locks the keyboard and trackpad the moment it opens. Every key, click, scroll, trackpad gesture, and media key is swallowed system-wide, and the cursor is frozen in place. An on-screen keyboard lights up each key as you wipe it and counts how many you have covered.

To finish, hold the space bar on its own for 5 seconds. Pressing any other key during the hold restarts it, so a cloth resting across the keyboard cannot end the session by accident. The app quits once you let go of space.

## Install

You need an Apple Silicon Mac on macOS 26 or newer.

1. Download the `KeyboardCleaner-<version>-macos-arm64.dmg` disk image from the [latest release](https://github.com/MaxAnderson95/keyboard-cleaner/releases/latest).
2. Open it and drag `Keyboard Cleaner` onto the `Applications` folder in its window.
3. Close the window and eject the `Keyboard Cleaner` disk image.
4. Open Keyboard Cleaner from Applications.
5. Allow Accessibility access when asked (System Settings > Privacy & Security > Accessibility). Cleaning starts on its own as soon as access is on.

Releases are signed with Developer ID and notarized, so updates keep the Accessibility grant. If you are upgrading from v0.1.0 or another ad-hoc signed build, grant Accessibility once more after the upgrade.

Keyboard Cleaner updates itself with [Sparkle](https://sparkle-project.org). It checks for a new release in the background but never interrupts a clean: when one is available, Sparkle's update alert appears after you finish and the keyboard is unlocked. The app quits when you skip or postpone the update; installing it quits as well, without another clean. Tick "Automatically download and install updates in the future" in that alert to install them on quit without asking. The Accessibility screen also shows the installed version and a Check for Updates button. Copies older than the first release with Sparkle do not update themselves, so download that release by hand once.

## Limits

- The Touch ID / power button is handled by hardware and still works. Pressing it can lock or sleep the Mac.
- If the app crashes or hangs, macOS removes or disables its event tap and input comes back on its own.

## Build from source

```sh
bash scripts/build-app.sh    # builds build/Keyboard Cleaner.app
bash scripts/build-dmg.sh "build/Keyboard Cleaner.app" build/KeyboardCleaner.dmg    # packages it as a disk image
bash scripts/test.sh         # runs the tests
bash scripts/make-icon.sh    # regenerates the app icon from assets/icon.svg
```

Releases are built by GitHub Actions from annotated `v*` tags.
