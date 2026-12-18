# FlowSafe release plan

## Current state

**Hold public release.** FlowSafe has a working offline tracker and a strong local storage design. Riverpod connects GoRouter, Drift repositories and independently testable services. The weak points are where screens coordinate writes, navigation and the device lifecycle. A successful restore can lose its confirmation screen, legacy files can outlive deletion, and tracking can record facts the user never supplied. This is a static review of the working tree, including the platform projects and locally resolved dependencies. The owner reports 129 passing tests and Android emulator verification of encryption, migration, export, restore, deletion and startup recovery. I did not run builds or tests, verify hardware protection or test iOS.

### Strengths

- **Private by design.** I found no account, backend, ad, analytics, crash collection or network initialization in [startup](../lib/main.dart) or the [app dependencies](../pubspec.yaml). Fonts are bundled. The [Android main manifest](../android/app/src/main/AndroidManifest.xml) disables backup and references [transfer exclusions](../android/app/src/main/res/xml/data_extraction_rules.xml).
- **Defensive storage.** [Encryption](../lib/data/local_db/database_encryption.dart) checks the cipher and verifies a converted copy before swapping files. [Startup recovery](../lib/app/startup_problem_screen.dart) offers retry and preserves unreadable data. [Deletion](../lib/services/security/data_deletion_service.dart) verifies key removal and uses a persistent marker to resume cleanup.
- **Portable records.** The [documented format](backup-format.md) separates password backups from device-bound Undo. [Codec tests](../test/services/backup_codec_test.dart) use independent vectors and tamper cases. [Transfer](../lib/services/backup/data_transfer_service.dart) applies changes in a database transaction. [Readable exports](../lib/features/my_data/presentation/export_screen.dart) require an explicit warning.
- **Useful separation of concerns.** [Providers](../lib/app/providers.dart) expose replaceable dependencies. [Calendar arithmetic](../lib/data/local_db/date_utils_local.dart) avoids elapsed-hour errors. [Prediction](../lib/services/predictions/prediction_service.dart) uses personal history, medians and windows, with no default cycle. [Shared themes](../lib/app/theme.dart) and the [day editor](../lib/widgets/flow_safe_day_sheet.dart) give accessibility fixes broad reach.

### Risks

- **Residual records.** [Database relocation](../lib/data/local_db/database_location.dart) can keep both copies or fall back to Documents. Delete All Data only sweeps `flowsafe_data`. A surviving plaintext database could be imported again on restart. The same file ignores a failed iOS backup exclusion. [AppDelegate](../ios/Runner/AppDelegate.swift) returns a result that the caller needs to enforce.
- **Unintended export copies.** [SystemFileAccess.save](../lib/services/backup/user_file_access.dart) assumes direct writes. The [locked](../pubspec.lock) `file_picker` 11.0.2 iOS source (`FilePickerPlugin.m`, lines 180–205, 398–406 and 701–706) writes bytes to app Documents before opening the picker. I found no removal in its success or cancel callbacks. Plain CSV/JSON could remain outside the excluded folder even after cancellation. Confirm on a device.
- **Unreliable recovery.** [Import](../lib/features/my_data/presentation/import_screen.dart) keeps completion in widget state. [Router refresh](../lib/app/router.dart) on restored settings is a hypothesis for the reported skip. [BackupService](../lib/services/backup/backup_service.dart) replaces the previous Undo file before the transaction succeeds, checks only existence and sets no expiry. Undo can silently erase later edits.
- **Misleading records and inaccessible history.** [Onboarding](../lib/features/onboarding/presentation/onboarding_screen.dart) turns a start date into medium flow. [Calendar](../lib/features/calendar/presentation/calendar_screen.dart) allows future entries and announces pain-only or note-only days as “not logged.” The [sparkline](../lib/features/insights/presentation/widgets/cycle_sparkline.dart) paints values without a screen-reader equivalent.
- **Unfinished release surface.** [Android release signing](../android/app/build.gradle.kts) uses the debug key. [Settings](../lib/features/settings/presentation/settings_screen.dart) advertises unavailable protections. [My Data](../lib/features/my_data/presentation/my_data_screen.dart) offers report sharing, but the [crash screen](../lib/features/crash_reports/presentation/crash_report_screen.dart) has a permanently empty list and the [service](../lib/services/crash/manual_crash_report_service.dart) produces only a sample. Remove the feature and its promises to honor the no-reporting rule.

## v1.0 release blockers

These are proposed product gates. Apply the shared gates to both stores and require each platform to pass its own device and distribution checks before publishing there.

| Gate | Evidence required to release |
| --- | --- |
| Storage and deletion | Interrupted upgrades preserve records. Backup exclusions work. No app-owned plaintext export survives cleanup. Deletion cannot resurrect older data. See milestone 1. |
| Recovery and ownership | Both restore entry points show accurate consequences, completion and time-limited Undo. Existing backups still open. New backups get stronger password guidance. See milestone 2. |
| Tracking and accessibility | No invented flow, future-driven forecast or silent overwrite. Core tasks work with large text and screen readers. See milestones 3 and 4. |
| Privacy in use | Background previews conceal sensitive screens. Ship a tested optional lock or explicitly defer it, remove its entry and disclose that anyone with an unlocked phone can open FlowSafe. See milestone 4. |
| Distribution | Signed builds pass physical-device tests and offline checks. Store disclosures match the binaries. No reporting, dormant controls or unsupported security claims. See milestone 5. |

Expanded history browsing, reminders and F-Droid distribution can follow v1.0. Hardware backing is unverified. Evidence is required for any hardware claim, and key storage must work safely on every supported device.

## Roadmap in priority order

### 1. Protect every local copy

**Goal.** Preserve records through upgrades and remove every app-owned copy when deletion is confirmed.

**Scope.** Cover the old Documents path, database sidecars, migration remnants, set-aside files, recovery snapshots and picker staging. Stop and offer retry if relocation or required iOS exclusion fails. Replace unsafe export staging with a controlled, backup-excluded path. Review [schema upgrades](../lib/data/local_db/app_database.dart) separately from plaintext conversion. The v3 rebuild drops tables before reinsertion without an explicit enclosing transaction in app code.

**Out of scope.** Deleting user-selected exports, promising physical erasure of flash blocks or changing the backup cipher.

**Acceptance criteria**

- Extend [relocation](../test/data/local_db/database_location_test.dart), [migration](../test/drift/migration_test.dart) and [deletion](../test/services/data_deletion_service_test.dart) tests. Exercise both locations occupied, partial moves, low storage, interruption after table drops, marker-write failure and key-store errors. Restart yields intact records or an actionable recovery screen. After confirmed successful deletion, two launches show empty history and a fresh key.
- On iOS, force [backup exclusion](https://developer.apple.com/documentation/foundation/urlresourcekey/isexcludedfrombackupkey) failure and verify no unprotected writes. Inspect Documents, caches and backup contents after save, cancel, failure, process kill and relaunch for all three formats. Verify Android backup and transfer exclusions too. Only intentionally saved external copies survive deletion.
- Cover “Start fresh” followed by restore and deletion. Distinguish a failed deletion request from pending cleanup. Never promise that reopening will finish deletion if the marker was never written.

**Main risks.** A second database may contain unique records. Preserve both until the user resolves the conflict or confirms deletion. Restrict cleanup to known app-owned files.

### 2. Make restore predictable and reversible

**Goal.** Let the user see what will change, verify the outcome and recover without losing later work.

**Scope.** Coordinate preview, snapshot, commit and completion across navigation. [Preview](../lib/services/backup/data_transfer_service.dart) counts days only. Equal dates with newer device edits can hide Replace, and symptom-only differences can look identical. [Undo](../lib/services/backup/backup_service.dart) reuses Replace, which combines onboarding flags with OR and therefore cannot always restore the original state. Address these cases and the eight-character minimum in the [password form](../lib/features/my_data/presentation/backup_password_screen.dart).

**Out of scope.** Cloud recovery, stored passwords, automatic exports and a new file format.

**Acceptance criteria**

- Reproduce the skip before assigning a cause. [Widget coverage](../test/widget/backup_screens_test.dart) uses an isolated screen and fake picker. The [router test](../test/widget/restore_after_delete_test.dart) stops at file selection. Run the full app with one shared Drift settings stream from Welcome after deletion and from My Data. For Merge and Replace, “Restore complete” stays visible until Done or Undo. Test Back, backgrounding and restart.
- Preview matches actual changes to days, conflicting fields, symptoms and settings. Test equal timestamps, older backups, identical data and device-only records. Explain whole-day overwrites. Only suppress actions that truly change nothing.
- Simulate key loss while the database is already open. [BackupService._deviceKey](../lib/services/backup/backup_service.dart) currently creates a key on a missing read. A replacement key could protect Undo while leaving the existing database unreadable on restart. Restrict key creation to database setup. Stop the restore before writing anything if the original key is unavailable and explain recovery options.
- Propose a 24-hour Undo window with visible expiry and “Discard now.” Reject expired Undo immediately and purge on launch, resume and access. Recover the previous valid snapshot if a second restore fails. Require confirmation of later edits at risk. Test exact rollback including onboarding, interrupted cleanup and deletion. Report a committed change accurately even if file cleanup fails.
- Offer accessible, entirely local passphrase feedback and a stronger creation minimum, proposed at 12 characters. Keep v1 passwords byte-compatible. Bound file reads before full allocation where [the picker](../lib/services/backup/user_file_access.dart) currently requests all bytes. Test oversized files and permitted Argon2 costs on low-memory hardware.

**Main risks.** Database commits and file renames can fail independently. A password meter can overstate protection. Keep the lost-password warning and explain that weak phrases may be guessed.

### 3. Make daily tracking and history trustworthy

**Goal.** Record only what the user chose and make each estimate traceable to their history.

**Scope.** Share date and write rules across onboarding, [Today](../lib/features/today/presentation/today_screen.dart), Calendar and the day sheet. Today accepts taps while the log is loading and recomputes the date on tap using previously displayed data. The sheet allows editing before hydration. Both risk overwriting a note or pain value. Add a shared local-day clock that refreshes on midnight, resume and time-zone change.

**Out of scope.** Fertility or contraceptive advice, diagnoses, trained models and changing the stored pain scale.

**Acceptance criteria**

- Skip after selecting a date creates no log. Change reopens the picker at the selected date and Cancel preserves it. Require explicit flow or represent a start with unknown intensity separately. Keep “No flow,” unrecorded flow and an absent day distinct. Provide an explicit way to delete one entry.
- With delayed reads, failed saves, rapid taps and an overnight resume, edits preserve unrelated fields and record identity. A failed save retains input and offers retry. Disable future logging and keep future-dated imports out of current statistics while preserving them for review. Test daylight-saving and year boundaries.
- Reconcile [Insights](../lib/features/insights/presentation/insights_screen.dart) and Today. The chart shows six raw intervals while summaries use up to twelve intervals of at least ten days. Label samples and exclusions. Replace “varied by up to” when the calculation uses the 80th percentile. Describe confidence as a history heuristic. Test zero or one start, irregular cycles, outliers, long gaps and a passed window without inventing a date or probability.
- Show logged days for the selected month, including pain and notes without flow. Provide a working retry instead of the current unsupported pull-down instruction. A month/year jump and full history beyond the five recent rows can follow release.

**Main risks.** A new start-only field needs schema and backup compatibility. Historic medium-flow entries cannot be reliably attributed to onboarding. Never rewrite them by inference.

### 4. Audit accessibility and protect the screen

**Goal.** Keep the pastel design readable and prevent casual exposure on a shared device.

**Scope.** Audit light and dark themes, focus, gestures, motion and app lifecycle. Add default app-switcher masking to [Android](../android/app/src/main/kotlin/io/github/dhyeypatel28/flowsafe/MainActivity.kt) and [iOS](../ios/Runner/SceneDelegate.swift). Prefer opt-in system authentication for app lock. Keep it independent of database key creation and portable backups.

**Out of scope.** A custom PIN recovery system, guaranteed prevention of all screenshots or requiring biometrics to retain access to records.

**Acceptance criteria**

- Fix [palette](../lib/app/flow_safe_colors.dart) combinations. Calculated text contrast is about 2.75:1 for sage on the Insights confidence pill and 3.70:1 for white on Heavy. The selected restore card uses a fixed pale background even with dark-theme text intended for dark surfaces. Verify rendered states against [WCAG contrast guidance](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html), including 4.5:1 for normal text.
- Add [Flutter accessibility tests](https://docs.flutter.dev/ui/accessibility/accessibility-testing) for labels, targets and contrast. On small phones at 200% text, verify Today’s grid, Calendar, Insights cards and restore controls remain usable. With TalkBack and VoiceOver, complete onboarding, log/edit, review chart values as text, back up, restore, undo and delete. Announce full dates, selected states and errors without reading private notes by default. Distinguish markers without color alone.
- Honor reduced effects consistently. Screens call `HapticFeedback` directly despite the [README](../README.md) and [wrapper](../lib/services/haptics/haptics_service.dart). Check transitions and selection animations too.
- Verify neutral recents previews from the editor, password and recovery screens. If lock ships, test cold start, resume, picker return, denied authentication, changed enrollment and unavailable credentials. No private frame or route appears before unlock. Cancellation preserves records.

**Main risks.** Authentication prompts can trigger lifecycle loops. Masking must preserve screen-reader focus and avoid locking users out of recovery.

### 5. Verify signed builds and prepare store listings

**Goal.** Release each platform only when its privacy promises are supported by the shipping build.

**Scope.** Use disposable records on physical Android and iOS devices. Verify release signing, dependency behavior, policy, listing and support materials. Review [iOS project settings](../ios/Runner.xcodeproj/project.pbxproj), [Info.plist](../ios/Runner/Info.plist) and [Swift dependencies](../ios/Runner.xcworkspace/xcshareddata/swiftpm/Package.resolved). The native [iOS test](../ios/RunnerTests/RunnerTests.swift) is a template.

**Out of scope.** Desktop/web release, telemetry, crash reporting and making F-Droid approval a store prerequisite.

**Acceptance criteria**

- Run analysis, the full Flutter suite and [device tests](../integration_test/on_device_backup_test.dart). The latter test cipher and key storage separately, but the round trip uses a test database and in-memory key store. Also exercise real startup, migration, reboot, key loss, system pickers, cross-platform backup exchange, Undo and deletion. Record build, OS, device and results without personal data.
- Verify [key storage](../lib/services/security/secure_key_service.dart), including iOS device-only, non-syncing Keychain behavior. Check the Android wrapping key’s [security level](https://developer.android.com/reference/android/security/keystore/KeyInfo) where supported. Document software or unknown results accurately. Reading a key back successfully cannot establish hardware backing.
- Replace debug signing. The existing local merged release manifest omits the INTERNET permission, but [debug](../android/app/src/debug/AndroidManifest.xml) and [profile](../android/app/src/profile/AndroidManifest.xml) request it. Keep those builds private. Reject any distributed APK/AAB with that permission. Check both signed apps for unexpected traffic and sensitive logs, then repeat core journeys in airplane mode.
- Remove the crash route, sample service and unavailable settings. Review empty prediction repositories and widget files, unused `ImportPreview` and `ExportManifest`, stub services, stale [tasks](../lib/ACTIONS.md) and the `sqlite3_flutter_libs` EOL dependency. Retain symptom data compatibility and test doubles. Recheck the active SQLite3MultipleCiphers build after dependency changes.
- Publish a public privacy policy for the listings and provide a readily accessible offline copy and policy link in the app. Explain retention, set-aside files, deletion limits and user-chosen destinations. Clarify that [CSV](../lib/services/backup/csv_export.dart) contains day rows only, JSON is readable and only `.flowsafe` restores. Use synthetic screenshots, final icons, accurate prediction limits and a support contact. Keep the app free.
- Complete Play [Data safety](https://support.google.com/googleplay/android-developer/answer/10787469) and [Health apps declaration](https://support.google.com/googleplay/android-developer/answer/14738291) under Period Tracking. Check [health disclosures](https://support.google.com/googleplay/android-developer/answer/16679511). Review Apple [privacy and health rules](https://developer.apple.com/app-store/review/guidelines/), [App Privacy](https://developer.apple.com/app-store/app-privacy-details/), privacy manifests and [encryption questions](https://developer.apple.com/help/app-store-connect/manage-app-information/determine-and-upload-app-encryption-documentation) against the archive.
- Record [F-Droid suitability](https://f-droid.org/docs/Inclusion_Policy/) separately. No root app license was visible. Verify public source and redistribution rights, dependency licenses, build instructions and whether the prebuilt SQLite3MultipleCiphers hook needs a source build. Eligibility remains open.

**Main risks.** Emulator success can mask native failures. Pinned dependencies can add permissions or staging behavior. Recheck store rules at submission.

### 6. Offer private local reminders after v1.0

**Goal.** Let people opt into a discreet prompt without exposing cycle details.

**Scope.** Replace [disabled switches](../lib/features/settings/presentation/notification_settings_screen.dart) and the [empty service](../lib/services/notifications/local_notification_service.dart) with OS-scheduled local reminders. Start with a daily check-in. Consider a window reminder only when an estimate exists.

**Out of scope.** Push, network delivery, automatic enrollment, sensitive notification text and exact prediction dates.

**Acceptance criteria**

- Default off. Request permission only after opt-in. Preview neutral wording and disclose that the OS may display the app name. Denial leaves tracking available. A tap respects app lock.
- Test offline delivery, reboot, clock changes and permission revocation. Reconcile schedules after edits, restore and Undo without importing consent. Disable and Delete All Data clear pending and delivered reminders. Repeat the release permission check.

**Main risks.** Even neutral timing can disclose a pattern. OS delivery may be delayed or suppressed.

## Product ideas · nice-to-have

- A device-only timeline with month and year filters and a way to jump from a cycle interval to the underlying logs.
- A private appointment summary with a chosen date range, notes excluded by default and a preview before any export.
- Optional symptom entry using the [existing table](../lib/data/local_db/tables/symptom_logs.dart), with per-entry deletion and matching restore previews.
- A local backup verification action that opens a file and shows counts without changing the database.

## Open questions for the owner

1. Should Android ship independently if iOS verification takes longer? Which OS versions and devices will receive release testing?
2. Should a period start without an intensity be a first-class record, or should onboarding ask for flow? How much history is enough to show an estimate?
3. Is 24 hours the right Undo window? Should any subsequent edit invalidate Undo or require a separate warning before replacing it?
4. Is a 12-character minimum plus offline feedback appropriate for new backups? Should the default export filename omit the app name for discretion?
5. Is optional app lock required for launch? If enabled, should it lock immediately on backgrounding or allow a short grace period?
6. Who owns the public privacy policy and support contact? Will the project publish source under a free software license and maintain an F-Droid build?
