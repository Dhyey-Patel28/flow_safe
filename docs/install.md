---
title: Install FlowSafe on Android
---

# Install FlowSafe on Android

FlowSafe is free. There is no store account, no sign-in and nothing to pay.

## Install

1. Open the [latest release](https://github.com/Dhyey-Patel28/flow_safe/releases/latest).
2. Download the file for your phone. Most phones from the last few years need
   **`FlowSafe-1.0.0-arm64-v8a.apk`**. Older 32-bit phones need
   `armeabi-v7a`. Emulators on a PC need `x86_64`.
3. Open the downloaded file. Android will ask you to allow installs from your
   browser or file manager just this once. This is normal for apps that do not
   come from a store.
4. Open FlowSafe.

## Check the download (optional)

Each release lists a SHA-256 checksum for every file. On Windows:
`certutil -hashfile FlowSafe-1.0.0-arm64-v8a.apk SHA256`

The app is signed with a key whose certificate fingerprint (SHA-256) is:

`8D:DD:5A:4F:94:FC:94:93:BC:FE:A2:DF:47:4F:89:B7:BF:76:16:F6:F2:67:DD:97:D9:BC:EE:D5:21:49:36:EB`

Android shows this when you inspect the app's signing certificate, and future
updates must match it.

## Updates

Use [Obtainium](https://github.com/ImranR98/Obtainium), a free app that
installs and updates apps straight from GitHub releases. Add
`https://github.com/Dhyey-Patel28/flow_safe` and choose the arm64 file. Or
come back to this page and install the new file over the old one. Your data is
kept.

## What it asks for

Notifications (only if you turn on the daily reminder), fingerprint or face
unlock (only if you turn on the app lock), vibration, and starting after a
reboot so a reminder survives it. It does **not** ask for internet access.

## Your data

Everything stays on your phone. Make an encrypted backup from My Data before
you change phones or uninstall: uninstalling removes your records.

## iPhone

Apple only allows apps on other people's iPhones through its paid developer
programme, so there is no free iPhone download. If you have a Mac you can
build FlowSafe from this repository for your own phone (see the README), and
technical users can sideload with a tool such as AltStore. An official iPhone
release depends on the project being able to cover Apple's yearly fee.

## Other free ways to get FlowSafe

- **IzzyOnDroid:** not available. Its inclusion policy does not accept apps whose
  code was largely written with AI tools, and FlowSafe falls in that category.
- **FlowSafe's own F-Droid repository:** add it to the F-Droid app for
  automatic updates. See [fdroid-repo.md](fdroid-repo.md).
- **F-Droid:** see [docs/fdroid.md](fdroid.md) for what is still open.
