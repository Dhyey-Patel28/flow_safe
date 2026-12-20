---
title: Project summary
---

# FlowSafe: project summary

A free, offline, privacy-first period tracker for Android and iOS, built as a
solo project. This page explains what it is, the decisions behind it, and how
it was built, including where AI tools were used.

## What it does

Log flow, pain, symptoms and notes in a few taps; see a calendar and honest
insights; protect it with a PIN and optional biometrics; back up, export or
delete everything. Nothing leaves the phone: no account, no server, no
analytics, and the release app requests no INTERNET permission.

## Decisions worth talking about

- **Privacy by construction, not by policy.** No network permission means the
  guarantee is enforced by the OS, and it is checked on the built APK, not just
  claimed.
- **Encrypted storage that never fails open.** Drift on SQLite3MultipleCiphers;
  the key lives in the platform keystore. If encryption cannot be set up the
  app stops and offers recovery, it does not fall back to plain text.
- **PIN handling.** 6-digit PIN hashed with Argon2id; lock after 30 seconds
  away; the screen behind the lock is hidden and stops animating.
- **Honest predictions.** The model (`PopulationCycleModel.v1`) gives a range
  and says how sure it is. Unlogged days are never read as "no period".
  It was checked offline against a public dataset (84% window coverage), and
  none of that data ships. See [cycle-model.md](cycle-model.md).
- **Backups you can trust.** Encrypted `.flowsafe` files with a documented
  format ([backup-format.md](backup-format.md)), import that keeps an undo
  copy, and a recovery screen that never discards ambiguous files.
- **Accessibility.** Works at 200% text, with screen readers and reduced
  motion; the mascot is drawn in code and respects those settings.
- **A personality without a cost.** Lumi, the mascot, is a `CustomPainter`
  with no assets or dependencies.

## Engineering

| | |
|---|---|
| Stack | Flutter, Riverpod, GoRouter, Drift, flutter_secure_storage, local_auth |
| Size | about 17,500 lines of app code and 10,000 lines of tests |
| Tests | 346 automated tests (unit, widget, migration, backup round-trips) |
| Quality gates | `flutter analyze` clean, `dart format`, tests on every change |
| Release | signed per-ABI APKs, checksums, permission and signature checks |
| Verified on | Android emulators (debug and release builds) |
| Not yet verified | a physical phone, iOS (needs a Mac), TalkBack and VoiceOver |

## How it was built

I set the product direction and the privacy rules, decided what to build and
in what order, and reviewed the results. Claude (an AI assistant) wrote much
of the Dart code, tests, documentation and graphics under that direction. The
app itself calls no AI service. Verification steps and their gaps are listed in
[release.md](release.md).

## Try it

Download a signed APK from the
[latest release](https://github.com/Dhyey-Patel28/flow_safe/releases/latest),
or watch the [walkthrough video](store-assets/flowsafe-walkthrough.mp4).
