# Releasing FlowSafe (Android)

1. Create an upload key once, on your own machine, and keep it safe and backed
   up. Losing it can block updates. Never commit it.

   keytool -genkey -v -keystore ~/flowsafe-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload

2. Create `android/key.properties` (already git-ignored) with:

   storePassword=...
   keyPassword=...
   keyAlias=upload
   storeFile=/full/path/to/flowsafe-upload.jks

3. Build: `flutter build appbundle --release`. Without key.properties the build
   is signed with the debug key and must not be published.

4. Before publishing, check on a release build: no INTERNET permission in the
   merged manifest, the app switcher hides the screen (FLAG_SECURE), the app
   lock works, a backup can be created and restored.

iOS needs a Mac: signing, Keychain behaviour, Face ID and the privacy cover are
all unverified until tested there.

## This machine's setup
An upload key was generated on this PC at `C:\Users\patel\flowsafe-keys\flowsafe-upload.jks`, and `android/key.properties` (git-ignored) points to it. Back up both the `.jks` file and the password in `key.properties` somewhere safe (a password manager and an offline copy). Enrol in Play App Signing when creating the app: then Google holds the real signing key and a lost upload key can be reset through Play support.

## Emulator verification log (2026-12-20)

Debug build on the Pixel 10 Pro emulator (Android 37, x86_64) with synthetic
data. No personal data. Not a substitute for a physical-device pass.

| Check | Result |
|---|---|
| Today screen at 200% font scale | Pass. Lumi stays visible at a smaller size, badge gives way to the heading, no overflow. |
| Flow logged, then full emulator reboot | Pass. The entry was still there, the app asked for unlock first, and the encrypted database opened. |
| Daily reminder turned on | Pass. One `RTC_WAKEUP` alarm for 20:00 appears under the app, delivered to the notification plugin's receiver. |
| Reboot with the reminder on, app not opened | Pass. The alarm was registered again by the boot receiver. |
| Notification actually shown at the scheduled time | Not tested. |
| Release-signed build on a second emulator (`FlowSafe_Release_Test`, same system image) | Installed and launched. Requested permissions: POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED, USE_FINGERPRINT, USE_BIOMETRIC, VIBRATE. No INTERNET. |
| Release build launched in airplane mode | Pass. It starts and stays in the foreground. |
| Release build screenshots | Black, as intended: the release build sets FLAG_SECURE, which also hides it in the app switcher and screen recordings. Debug builds are capturable. |
| Release logcat after launch | Only system and framework lines. No app-level output and no record data. |
| Release core journeys (onboarding, log, backup) in airplane mode | Not done. The screen cannot be captured and the accessibility tree is empty without a screen reader, so driving it blind is unreliable. Do this by hand on a physical device. |
| iOS (Face ID, Keychain, notifications) | Not tested. Needs a Mac and an iPhone. |

## Emulator play-test (2026-12-20)

Debug build on the `Pixel_10_Pro` emulator, synthetic data, driven by `adb`
taps while screen-recording (the video in `docs/store-assets/`).

| Check | Result |
|---|---|
| Unlock with fingerprint, Today, tap Lumi, log Medium then Light | Pass. |
| Pain, symptoms and a note on the day sheet, then Save | Pass. The note and symptoms were still there when reopened. |
| Calendar: open a past day, move between months | Pass. |
| Insights, My Data, Privacy Check, App lock, Daily reminder screens | Pass. All render and go back correctly. |
| A "logged" toast covered the Save button of the day sheet | **Bug found and fixed.** The sheet now hides any open toast first. |
| Back from a root tab | Leaves the app, which is normal Android behaviour. |
| Physical device, TalkBack, iOS | Still not tested. |
