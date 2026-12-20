# On-device model and hardening plan

## What the "model" is today (honest status)

FlowSafe's estimates come from a **hand-set population prior**, not a trained
model: cycles centre on 29 days, the between-person spread is 4 days and the
within-person spread is 3 days (see [cycle-model.md](cycle-model.md)). It is
blended with the person's own cycles and drops out after three counted cycles.
The numbers come from published summaries (Bull et al. 2019, FIGO ranges), but
nothing has been fitted to data or validated. The app says so on screen.

## What a trained model can and cannot do

Public data gives **cycle and period lengths**. It does not give how heavy
someone's flow will be, so "predicting flow" is out of scope. A realistic,
honest model predicts:

- when the next period is likely to start (a window, not a date)
- how much a person's cycles vary, so the window width is earned
- typical period duration

Inputs are only the person's own counted cycle lengths, read on the phone. The
model has no network access, stores nothing, and sends nothing.

## Decision: no single-dataset trained model

The public datasets found are narrow, so a model fitted to one of them would
not "represent every woman and girl":

| Source | Who it covers | Who it leaves out |
| --- | --- | --- |
| [Creighton Model data, Univ. of Utah](https://hive.utah.edu/concern/datasets/7h149p93m?locale=en) (3,324 cycles, 581 women, 1990-2013) | North American users of a fertility awareness method, who tend to track carefully and have regular cycles | Teenagers, perimenopause, hormonal contraception, irregular cycles, anyone outside North America |
| [Bull et al. 2019](https://pubmed.ncbi.nlm.nih.gov/31482137/) (612,613 cycles; summary statistics only, raw data not confirmed public) | App users aged 18-45, BMI 15-50, no hormonal contraception in the last 12 months | Under 18, over 45, hormonal contraception, selection towards people who use a fertility app |
| Clue / Columbia study (arXiv 1909.11211; summary statistics only) | Clue app users | Same selection effects |

So nothing is downloaded, and FlowSafe does not claim a trained model. Instead:

1. **Personal first.** Estimates adapt to the person's own counted cycles,
   with a deliberately wide window while there is little history.
2. **Show the track record.** Insights now replays the person's own history
   and says how often the window FlowSafe would have shown beforehand
   contained the real start ("How it has done for you", from
   [track_record_service.dart](../lib/services/predictions/track_record_service.dart)).
   It runs only on the phone, stores nothing, and shows nothing until three
   periods can be compared. People the prior fits badly simply see more
   misses, instead of false confidence.
3. **Say where it does not apply.** Notes already flag very long, very short
   and unpredictable cycles. Still to add: plain wording that estimates are
   least reliable in the first years after the first period, around
   perimenopause, after pregnancy and on hormonal contraception.
4. **Priors from reviewed literature, not one file.** Any change to the
   built-in prior (29 days, 4 and 3 days of spread) should come from a
   written review of several sources, with life-stage differences, cited in
   `cycle-model.md`. That research is done by the maintainer (see below).
5. **Keep the guarantees:** no INTERNET permission, no analytics, no stored or
   sent model inputs, and no advice beyond timing windows.

### Research by the maintainer (read-only)

The maintainer compiles a table of published, citable cycle-length statistics by life
stage (first years after menarche, 18-45 by age, BMI, PCOS, perimenopause,
postpartum, hormonal contraception), noting study populations and gaps. It
downloads nothing and edits nothing. FlowSafe's prior changes only after the
result is reviewed.

## Hardening work, in order

1. Remaining emulator checks: interrupted database move, upgrade from old
   database versions, two restores in a row, midnight change, unusual histories.
2. Accessibility pass (large text, screen reader labels, contrast).
3. Android release signing with a real key (the build still uses the debug key).
4. A physical iPhone check of backup exclusion, export staging and file
   protection, which cannot be verified on Windows.
5. Settings screen cleanup: remove controls for features that do not exist.

## Seventh maintainer review: status (December 2026)

Done: Back is blocked during Delete All Data (with a regression test); restore,
Undo and onboarding wait for the settings provider to match the database
before navigating, and say honestly if it is slow; a destination holding only
orphan database side files is no longer treated as a new install; the replay
compares calendar-day numbers; a one-day period needs "No flow" on the very
next day; the track record card, estimate-passed text and startup problem text
were reworded.

Still open, in order:

1. **DONE (needs maintainer review):** Recovery options screen for persistent migration conflicts (see `lib/services/recovery/recovery_service.dart`). Original intent: Never
   discard or merge ambiguous files automatically. Options: try again; show
   details; save an encrypted recovery archive of every related file (its own
   format, distinct from `.flowsafe`); restore a verified backup; start with
   empty records only after explicit confirmation, keeping the old files and
   key. Must be resumable. The existing "start fresh" must not be enabled for
   migration errors as it is.
2. Make the deletion operation independent of the screen's lifetime.
3. Treat long runs of unlogged days inside a period as unknown duration, and
   show how many periods the duration figure rests on.
4. Make the track record explicitly retrospective when many periods were
   entered in one session (compare creation times).
5. Reach the "less reliable" note from Today's estimate.
6. Verify a time-zone change while the app is open on a real device.
7. Debug and profile manifests request INTERNET (normal for Flutter tooling);
   release must stay free of it, re-checked on each release build.

### Recovery options: what was built and what is left

Built: for `relocate` and `orphaned-copy` startup errors the problem screen
offers "Recovery options": a names-and-sizes list of every database-related
file in private storage and the old folder; a password-encrypted recovery
copy (`.recovery`, its own JSON format inside the `.flowsafe` cipher); and
"Start with empty records", which moves every such file unchanged into
`flowsafe_data/set-aside-<time>/` (resumable, never overwrites) and lets
FlowSafe open. Delete All Data shreds the set-aside folder too. Verified on
the emulator: the moved database was byte-identical to the backup.

Not built / open questions: restoring a recovery copy (it is for this phone
and for support, not self-service); a separate key identity for the fresh
database (the existing key is kept so set-aside files stay readable by this
phone); showing the screen for errors other than the two leftover-file
cases; a way to bring set-aside files back.

### Eighth maintainer review (recovery) status

Fixed: recovery now writes a manifest first and uses a brand-new, uniquely
named folder per run; an interrupted move is finished at launch, before
relocation, encryption or opening, and an unreadable marker or manifest
(or a manifest naming anything but exact FlowSafe database file names) blocks
startup with `FS-MIGRATE-recovery-pending`; archives include files an
interrupted move already set aside; exact `.relocating` names only; a
service-level password check; a size limit (48 MiB) with a clear message; the
iOS staged `.recovery` copy is recognised by cleanup and Delete All Data and
treated as encrypted; the old "Start fresh" now uses the same mechanism; the
inventory distinguishes "couldn't inspect" from "none found"; "copy saved" is
tied to the exact file list; wording corrected. Verified on the emulator:
an interrupted manifest is finished silently at launch, and a damaged one
blocks startup.

Still open: recovery files are preserved byte-for-byte and are not
re-encrypted, so a plaintext leftover stays plaintext while set aside (the
screens say so; the My Data privacy check does not yet mention it); give
`.recovery` its own file header so the importer can refuse it before asking
for a password; a narrower "try to keep my current records" option; recovery
routes for the other migration stages (`cleanup-unverified`, `verify`, ...);
verify the saved file's size after the system dialog.

### Ninth review (recovery re-review) status

Fixed: a manifest is now validated in full before anything moves (non-empty,
no duplicates, only real source places, its own folder id, every file in
exactly one of source or destination, and a complete inventory of each place
it covers, so a WAL-only manifest next to a main database is refused); two
waiting moves, or a folder with both markers, are refused; a destination that
already exists is refused instead of renamed to `.copyN`; folders are created
exclusively (`createTemp`); archives record each file's original location
and move folder; encryption-conversion files that still have a WAL, shm or
journal are never renamed away from it (`conversion-sidecars`); startup,
recovery, archive and Delete All Data now share one operation gate, and the
startup screen disables its buttons while files are being set aside; startup
order is pending deletion, export clean-up, iOS backup-exclusion check, then
recovery; export clean-up matches exactly the two names FlowSafe creates;
every migration stage now has Recovery options; wording corrected. Verified
on the emulator: a WAL-only manifest next to a main database is refused and
nothing moves.

Not done: a `.recovery` header of its own for the importer; a narrower "keep
my current records" option; verifying a saved file's size after the system
dialog; a key-error "recovery copy" route; Delete All Data combined with an
interrupted set-aside is covered by the sweep but has no dedicated test. A
set-aside marker from the first emulator-only build (plain text) is refused;
it never shipped.

### Tenth review (third recovery re-review) status

Fixed: manifest completeness is now checked in every source directory, not
only those the manifest names, and the move folder (including `old-folder`
being a real directory) is checked for unexpected database files; a link or
folder wearing a database file name is refused instead of ignored;
`recoverInterruptedMigration` never renames, promotes over or destroys a
plaintext original that still has a log or journal, and refuses a promotion
when a log sits under the database's own name; the path-trick test now really
exercises the name rule; lock-release tests; startup and recovery wording
no longer says nothing was changed or deleted.

Open, by decision: (1) the lock ends when the database connection is handed
to Drift, so it does not cover Drift's own background open or provider
disposal; coordinating the database lifecycle, restore/undo snapshots and
deletion needs a defined acquisition order (wrapping restore in the lock
would deadlock against Drift's lazy open) and is the next hardening task;
(2) manifests written by earlier emulator-only builds are refused (never
shipped); (3) link-creation tests are skipped on Windows. Also still open:
pending-deletion failure has no screen of its own, and a combined test of a
real pending-deletion marker with a half-finished move.

## App lock (added 2026-12-18)

A six-digit PIN gates the screens; optional fingerprint/face unlock is a
shortcut on top. It is a gate, **not** encryption: the database key does not
depend on the PIN.

- PIN stored as a salted Argon2id hash (16 MiB, 2 passes) in the platform
  secure storage, never the PIN itself. Failed tries are saved *before* each
  check; five free tries, then waits of 30 s, 1 min, 5 min, 15 min, 1 h.
  A clock set far ahead is capped at 1 h.
- Locks at launch, and after 30 s away (a clock moved backwards also locks).
  The app underneath stays mounted but is hidden from sight, touch, focus and
  screen readers; it is covered whenever the app is not in front.
- Unreadable or damaged lock storage keeps the app closed ("couldn't check
  its lock") instead of treating it as "no lock".
- Forgot PIN: only route is erasing all FlowSafe data (explained first).
  Delete All Data also removes the lock.
- No new network use. Android adds `USE_BIOMETRIC`; iOS adds
  `NSFaceIDUsageDescription`. New dependency: `local_auth`.

Not done / unverified:
- Fingerprint/face unlock is untested on real hardware (emulator has no
  enrolled sensor in this setup). iOS entirely unverified until a Mac.
- Android 8 and older: local_auth wants an AppCompat launch theme. Adding it
  failed to link, so it is not done; fingerprint on those versions is
  unverified (the PIN is unaffected).
- Android's recent-apps thumbnail is not guaranteed hidden (needs
  `FLAG_SECURE` through a small native channel).
- The lock is not yet part of the file-operation lock order (Drift open,
  restore/undo): the database still opens before the PIN is entered.

## App lock review fixes (2026-12-18)
Fixed after the maintainer review: a missing lock record now fails closed (a separate
"lock expected" marker; verify throws instead of unlocking); answers from an
earlier session are ignored (session counter, new session on every re-lock,
which also clears half-typed PINs); the lock screen has its own
ScaffoldMessenger and snackbars are cleared when the app is left; startup
recovery screen sits behind the same gate and offers a confirmed erase;
Forgot PIN needs an acknowledgement, cannot overlap a PIN check, and only
finishes once the lock record is really removed; Delete All Data resyncs the
gate; PIN setup cannot be backed out mid-save; PIN flow waits end by
themselves; biometric errors of any kind fall back to the PIN; a far-future
wait is shortened and saved; several over-confident copy lines reworded.

Still open: monotonic clock for waits; Android write durability unverified;
AppCompat launch theme for Android 8 and older; PIN needed before enabling the
fingerprint shortcut; pending-deletion recovery does not clear the lock;
database opens before the PIN; calendar targets under 48dp on very
narrow phones; Heavy tile contrast and chart text alternative; expandable card
labels; Today failure copy and track-record wording follow-ups.

FLAG_SECURE: release builds (not debug) hide the Android app-switcher thumbnail and block screenshots. Compiles; not yet checked on a release build or on iOS (iOS relies on the in-app privacy cover).

Batch 2026-12-18 (later): gaps between period starts longer than 120 days are
treated as unlogged periods and left out of estimates; the PIN record is now
cleared inside the deletion itself, including interrupted deletions finished at
startup (a failure keeps the deletion pending); Heavy flow tile darkened to
4.75:1 contrast; Insights wording tightened; release signing reads
android/key.properties (see docs/release.md); calendar day targets widened.
Edge case: if a startup deletion clears the lock after the gate already showed
the PIN screen, the screen errors until the app is reopened; Forgot PIN works.
