# FlowSafe

A free, private, offline period tracker for Android and iOS, with a small
companion called Lumi.

- **Your data stays on your phone.** No account, no cloud, no analytics, no
  ads. The release app asks for no internet permission at all.
- **Encrypted at rest.** Records live in an encrypted database. An optional
  PIN (with fingerprint or face shortcut) locks the app.
- **Honest predictions.** The next period is shown as a range with a plain
  note about how sure it is, never as a promise. Days you did not log are
  never treated as "none". See [how the estimate works](docs/cycle-model.md).
- **Yours to take.** Encrypted backups, readable exports, and one-tap delete.
- **Calm and accessible.** Large text, screen readers and reduced motion are
  supported.

FlowSafe is not a medical device and gives no medical advice. See a doctor
about any health concern.

<p align="center">
  <a href="docs/store-assets/flowsafe-walkthrough.mp4">
    <img src="docs/store-assets/flowsafe-walkthrough-preview.gif" width="300" alt="Animated walkthrough of FlowSafe: logging flow, the calendar, insights, privacy check and app lock">
  </a><br>
  <sub>A real run on an Android emulator. <a href="docs/store-assets/flowsafe-walkthrough.mp4">Full video (1 min)</a>.</sub>
</p>

<p align="center">
  <img src="docs/store-assets/play-screenshots/01-today.png" width="220" alt="Today screen">
  <img src="docs/store-assets/play-screenshots/02-calendar.png" width="220" alt="Calendar">
  <img src="docs/store-assets/play-screenshots/04-insights.png" width="220" alt="Insights">
</p>

[Privacy policy](https://dhyey-patel28.github.io/flow_safe/PRIVACY) ·
[Promo video](docs/store-assets/flowsafe-promo.mp4) ·
[Project summary](docs/project-summary.md) ·
[Release notes for maintainers](docs/release.md) ·
[F-Droid assessment](docs/fdroid.md)

## Install (Android, free)

Download the APK from the [latest release](https://github.com/Dhyey-Patel28/flow_safe/releases/latest)
and open it, or follow the [install guide](docs/install.md). Updates can come
through [Obtainium](https://github.com/ImranR98/Obtainium) or
[FlowSafe's own F-Droid repository](docs/fdroid-repo.md). iPhone: see
[docs/install.md](docs/install.md#iphone).

## Build and test

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run
```

Needs a recent stable Flutter SDK. Release builds need your own signing key;
see [docs/release.md](docs/release.md).

## Contributing

Issues and pull requests are welcome. Please keep to the project's
principles above: no network access, no telemetry, nothing that stores or
sends health data off the device. Run `dart format`, `flutter analyze` and
`flutter test` before opening a pull request.

## Licence

Apache-2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).

## Code generation (Drift)

The persistence layer uses [Drift](https://drift.simonbinder.eu/), which generates
`*.g.dart` files from the table and DAO definitions under `lib/data/local_db/`.
Run codegen after pulling new changes or editing any table/DAO/database file:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

Use `dart run build_runner watch` while iterating on schema or DAO changes to
regenerate automatically.

### Schema changes and migrations

Every released schema is snapshotted in `drift_schemas/`, and
`test/drift/migration_test.dart` upgrades real old-version databases and
checks the result against a fresh install. When you change a table:

1. Bump `schemaVersion` in `lib/data/local_db/app_database.dart` and add the
   `onUpgrade` step.
2. Regenerate code, then snapshot the new schema and the test helpers:

```bash
dart run build_runner build --delete-conflicting-outputs
dart run drift_dev schema dump lib/data/local_db/app_database.dart drift_schemas/drift_schema_vN.json
dart run drift_dev schema generate --data-classes --companions drift_schemas/ test/drift/generated/
```

3. Add a data-preserving case to `test/drift/migration_test.dart`.

Calendar days are stored as `YYYY-MM-DD` text, never as timestamps, so a
logged day cannot shift when the device changes time zone.

## Privacy-relevant storage notes

- The database lives in Application Support under `flowsafe_data/`, which is
  excluded from iCloud/computer backups and device migration on iOS (see
  `ios/Runner/AppDelegate.swift`). On Android, `allowBackup="false"` plus
  `res/xml/data_extraction_rules.xml` exclude all app data from cloud backup
  and device-to-device transfer.
- Fonts are bundled in `assets/fonts/`; the app makes no network requests.
- The database is encrypted at rest with SQLite3MultipleCiphers
  (ChaCha20-Poly1305), selected through the `sqlite3` build hook in
  `pubspec.yaml`. Its random 256-bit key lives in the Android Keystore /
  iOS Keychain (`lib/services/security/secure_key_service.dart`) and is never
  exported. Existing unencrypted databases are converted on first launch with
  a verified, crash-safe procedure (`lib/data/local_db/database_encryption.dart`).
- "Delete all data" destroys the key first, then overwrites and removes every
  file; an interrupted deletion is completed on the next launch.

## Backups

`.flowsafe` backups use Argon2id + AES-256-GCM; the format is documented in
[docs/backup-format.md](docs/backup-format.md).
[`tool/flowsafe_backup.py`](tool/flowsafe_backup.py) is an independent
reference implementation (pyca/cryptography) that can open a backup without
the app, and generates the test vectors in `test/fixtures/crypto/`:

```bash
python tool/flowsafe_backup.py decrypt FlowSafe-2026-11-02.flowsafe
python tool/flowsafe_backup.py vectors test/fixtures/crypto
```

## On-device tests

`integration_test/` checks the crypto, encryption and backup round trip on a
real device. **Always pass `--no-uninstall`, and make sure the device has
free storage**: if installing fails, the Flutter tool falls back to
uninstalling the app, which deletes its data.

```bash
flutter test integration_test -d <device-id> --no-uninstall
```

## Tests

```bash
flutter test
```

Repository tests open an in-memory SQLite database via `NativeDatabase.memory()`,
so no platform channels are needed. Widget tests use the `InMemory*Repository`
classes from `lib/data/repositories_memory/` as Riverpod overrides.

## Design system

FlowSafe ships a small, opinionated design system so every screen can be
assembled from the same primitives.

- **Tokens** ([lib/app/flow_safe_tokens.dart](lib/app/flow_safe_tokens.dart)) —
  `Insets`, `Radii`, `Elevations`, and `Motion` (durations + curves). Use these
  instead of magic numbers; never hand-roll a duration or radius.
- **Colors** ([lib/app/flow_safe_colors.dart](lib/app/flow_safe_colors.dart)) —
  the cream surface, sage primary, soft burgundy flow scale, plus the text /
  border / accent tokens. Prefer `colorScheme.*` (driven by these) over raw
  hex literals so dark mode and theming stay consistent.
- **Theme** ([lib/app/theme.dart](lib/app/theme.dart)) — full Material 3
  light + dark themes wired with component themes for buttons, chips, sliders,
  switches, list tiles, dialogs, and bottom sheets. Most surfaces should not
  need to override these.
- **Chrome** — every screen uses
  [`FlowSafeAppBar`](lib/widgets/flow_safe_app_bar.dart) (or its
  `FlowSafeSliverAppBar.large` variant) for a consistent title and status-bar
  styling. Avoid raw `AppBar`s in feature code.
- **Section primitives** —
  [`FlowSafeSectionCard`](lib/widgets/flow_safe_section_card.dart),
  [`FlowSafeListTile`](lib/widgets/flow_safe_list_tile.dart),
  [`FlowSafeEmptyState`](lib/widgets/flow_safe_empty_state.dart),
  [`FlowSafeSkeleton`](lib/widgets/flow_safe_skeleton.dart), and the small
  `CustomPainter` set in
  [`flow_safe_illustration.dart`](lib/widgets/flow_safe_illustration.dart)
  cover most screen layouts without bringing in image assets.
- **Day sheet** — the shared
  [`FlowSafeDaySheet`](lib/widgets/flow_safe_day_sheet.dart) collects flow,
  pain, and a note in one save. Both Today and Calendar present it.
- **Haptics** — wrap haptic calls in
  [`Haptics`](lib/services/haptics/haptics_service.dart), which automatically
  respects `MediaQuery.disableAnimations` as a "reduced effects" hint.
- **Motion** — page transitions go through go_router's
  `CustomTransitionPage` fade-through. Tile selection, prediction headlines,
  and day-sheet hand-offs lean on `AnimatedScale`, `AnimatedSwitcher`, and
  `Hero` driven by the durations in `Motion.*`.
