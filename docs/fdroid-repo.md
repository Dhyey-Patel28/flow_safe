---
title: FlowSafe's own F-Droid repository
---

# FlowSafe's own F-Droid repository

A free way to install FlowSafe and get updates automatically with the
[F-Droid](https://f-droid.org/) app (or any client that supports custom
repositories). It is hosted on this site, run by the developer, and costs
nothing. It is separate from the official F-Droid store.

## Add it

1. Install the F-Droid app.
2. Open **Settings > Repositories > +** (the add button).
3. Enter the address and the fingerprint below, then confirm.

| | |
|---|---|
| Address | `https://dhyey-patel28.github.io/flow_safe/fdroid/repo` |
| Fingerprint (SHA-256) | `F42FCC4C8BC282C9FC4F12CBFA0FC2727441578519A988B9E244754CD802C846` |

On the phone, you can also open
[this link](https://dhyey-patel28.github.io/flow_safe/fdroid/repo?fingerprint=F42FCC4C8BC282C9FC4F12CBFA0FC2727441578519A988B9E244754CD802C846)
and let F-Droid handle it. Check that the fingerprint shown matches the one
above before you accept.

After adding it, search for **FlowSafe** in F-Droid, install it, and updates
will appear there.

## What is in it

- Signed APKs for 64-bit ARM (most phones) and 32-bit ARM (older phones).
- The APKs are the same files as the
  [GitHub release](https://github.com/Dhyey-Patel28/flow_safe/releases/latest),
  signed with the same app key.
- No trackers, no ads, and the app asks for no internet permission.

## Two keys

- The **app key** signs the APKs. Its certificate SHA-256 is
  `8ddd5a4f94fc9493bcfea2df474f89b7bf7616f6f267dd97d9bceed5214936eb`.
- The **repository key** signs the list of apps. Its fingerprint is the one
  above. If this key were lost, the repository would have to be added again
  under a new fingerprint.

## Status

Tested with F-Droid 2.0.3 on an Android 16 emulator: the repository was added
from the link, synced, listed FlowSafe with its icon, screenshots and
description, downloaded the APK, and installed it as an update over the existing
build (same signature). The app then opened normally. It has not yet been tried
on a physical phone.

What to expect when installing:

- Android asks you to allow F-Droid to install apps. That is a normal one-time
  step, and you can turn it off again afterward.
- On phones with Google Play, Play Protect may offer to send the app to Google
  for a scan because it has not seen a new app before. That is your choice; the
  app itself never sends anything anywhere.

If adding the repository fails, please
[open an issue](https://github.com/Dhyey-Patel28/flow_safe/issues) and use the
GitHub release in the meantime.

Maintainers: the repository is built by `tool/repo/build_repo.py`. It publishes
both the old (v1) and current (v2) index. GitHub Pages compresses `.json` files in
a way that breaks the F-Droid client, so the v2 index is stored as
`index-v2-data.jar`.
