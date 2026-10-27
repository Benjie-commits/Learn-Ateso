---
name: run-app
description: Launch and run the Learn Ateso Flutter app (e.g. for a demo, screenshot, or manual check). Use whenever asked to run, start, launch, or show the app running. Only the Android emulator is a reliable target on this dev machine — Windows desktop isn't configured and Chrome renders a blank page.
---

# Running Learn Ateso

This is a Flutter app (`lib/main.dart`). Only Android is buildable on this
dev machine (per `STATUS.md`) — confirmed by testing:

- `flutter run -d windows` fails: "No Windows desktop project configured."
- `flutter run -d chrome` launches but the tab stays a blank white page.
- The Android emulator works and is the reliable path for demos.

## Steps

1. Check for a running/available emulator:
   ```
   flutter emulators
   ```
   The configured AVD is `medium_phone` (Generic, Android, "Medium Phone").

2. Launch it (skip if `flutter devices` already shows `emulator-5554`).
   **Don't use `flutter emulators --launch`** — on a cold boot this AVD comes
   up with no DNS servers set, so hostname resolution (including
   `firestore.googleapis.com`) silently fails while raw IP connectivity still
   works. Launch the emulator binary directly with DNS servers instead:
   ```
   emulator -avd medium_phone -dns-server 8.8.8.8,1.1.1.1
   ```
   (run this in the background — it's a long-lived process). Boot takes
   roughly 1-2 minutes. Poll until it's actually ready — right after launch
   `flutter devices` reports `Device emulator-5554 is offline`, which is
   normal mid-boot, not a failure:
   ```
   until adb devices | grep -q "emulator-5554[[:space:]]*device"; do sleep 3; done
   ```
   If the emulator was already launched without the DNS flag (e.g. Firestore
   data isn't showing up, or you see `UnknownHostException` /
   `Unable to resolve host "firestore.googleapis.com"` in the `flutter run`
   logs), fix it without reinstalling the app: `adb emu kill`, then relaunch
   with the command above and rerun `flutter run -d emulator-5554`.

3. Run the app on it:
   ```
   flutter run -d emulator-5554
   ```
   First build runs a Gradle `assembleDebug` task that can take ~2 minutes.
   Look for `Built build\app\outputs\flutter-apk\app-debug.apk` and
   `Installing build\app\outputs\flutter-apk\app-debug.apk...` to confirm
   success.

4. Ignore noisy but harmless logcat lines during/after launch — they are not
   failures:
   - `E/GoogleApiManager ... SecurityException: Unknown calling package name
     'com.google.android.gms'`
   - `W/FlagStore ... Phenotype.API is not available on this device`

   Actual failure signals to watch for instead: `BUILD FAILED`, `FAILURE:`,
   `lost connection to device`, `no devices found`, uncaught `Exception:` in
   `I/flutter` lines.

## Notes

- This is a background/long-running command (`flutter run` stays attached
  with hot-reload); launch it with the shell tool's background mode and
  watch its output rather than waiting on it synchronously.
- Firebase (`learn-ateso` project, Firestore + Auth) is wired in and used by
  default — no local backend needs to be started separately.
- For driving the emulator UI (tapping buttons, etc.), see the
  `feedback_emulator_testing` memory: use `uiautomator dump` to locate tap
  targets, and expect occasional AVD DNS / black-screen quirks unrelated to
  the app itself.
