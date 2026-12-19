import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../data/local_db/app_database.dart';
import '../../data/local_db/date_utils_local.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/cycle_day_log.dart';
import '../../data/models/flow_level.dart';
import '../../data/models/symptom_log.dart';
import 'data_snapshot.dart';

enum RestoreMode {
  /// Add days the device does not have. If both have the same day, keep
  /// whichever was edited most recently, as a whole (its note and pain
  /// level too). Days only on the device are kept.
  merge,

  /// Make the device match the backup exactly.
  replace,
}

/// What a restore would do, shown before anything changes.
class RestorePreview {
  const RestorePreview({
    required this.backupDays,
    required this.deviceDays,
    required this.newDays,
    required this.newerInBackup,
    required this.keptOnDevice,
    required this.identicalDays,
    required this.deviceOnlyDays,
    required this.newSymptoms,
    required this.deviceOnlySymptoms,
    this.changedSymptoms = 0,
    this.onboardingGained = false,
    this.mergeTakesPrivacy = false,
    this.mergeKeepsDevicePrivacy = false,
    required this.symptomsDiffer,
    required this.mergeChangesSettings,
    required this.replaceChangesSettings,
    this.setupKeptDespiteBackup = false,
  });

  final int backupDays;
  final int deviceDays;

  /// Days only in the backup.
  final int newDays;

  /// Same day on both, backup edited more recently (merge takes backup).
  final int newerInBackup;

  /// Same day on both with different content, where the device's version
  /// is at least as recent (merge keeps the device's version).
  final int keptOnDevice;

  /// Same day with identical content: nothing to do.
  final int identicalDays;

  /// Days only on the device (replace removes them; merge keeps them).
  final int deviceOnlyDays;

  /// Symptom entries only in the backup (merge adds them).
  final int newSymptoms;

  /// Symptom entries only on the device (replace removes them).
  final int deviceOnlySymptoms;

  /// Symptom entries on both, with the same id but different content.
  /// Symptoms have no edit time: merge keeps the phone's, replace takes the
  /// backup's.
  final int changedSymptoms;

  /// The backup finished setup and this phone hasn't: both modes mark
  /// FlowSafe as set up.
  final bool onboardingGained;

  /// This phone holds no logs, so merge takes the backup's (different)
  /// privacy setting too.
  final bool mergeTakesPrivacy;

  /// The privacy settings differ and merge keeps this phone's (it has logs).
  final bool mergeKeepsDevicePrivacy;

  /// The backup's symptom entries differ from the device's in any way.
  final bool symptomsDiffer;

  final bool mergeChangesSettings;
  final bool replaceChangesSettings;

  /// This phone finished setup but the backup didn't: Replace keeps the
  /// phone set up rather than sending the person through setup again.
  final bool setupKeptDespiteBackup;

  /// True when merging would change nothing (e.g. importing the same
  /// backup twice).
  bool get mergeChangesNothing =>
      newDays == 0 &&
      newerInBackup == 0 &&
      newSymptoms == 0 &&
      !mergeChangesSettings;

  /// True when replacing would change nothing either.
  bool get replaceChangesNothing =>
      mergeChangesNothing &&
      deviceOnlyDays == 0 &&
      keptOnDevice == 0 &&
      !symptomsDiffer &&
      !replaceChangesSettings;
}

class RestoreResult {
  const RestoreResult({required this.daysAfter, required this.changedDays});

  final int daysAfter;
  final int changedDays;
}

/// Reads a full [DataSnapshot] from the database and applies one back.
/// Every restore runs in a single transaction: it either completes fully or
/// leaves the database exactly as it was.
class DataTransferService {
  DataTransferService(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;
  static const _uuid = Uuid();

  Future<DataSnapshot> readSnapshot() async {
    final days = await (_db.select(
      _db.cycleDayLogs,
    )..orderBy([(t) => OrderingTerm.asc(t.date)])).get();
    final symptoms = await (_db.select(
      _db.symptomLogs,
    )..orderBy([(t) => OrderingTerm.asc(t.date)])).get();
    final settings = await _db.settingsDao.readSingleton();
    return DataSnapshot(
      exportedAt: _clock(),
      settings: settings == null
          ? const AppSettings()
          : AppSettings(
              notificationPrivacyMode: NotificationPrivacyMode.values
                  .firstWhere(
                    (m) => m.name == settings.notificationPrivacyMode,
                    orElse: () => NotificationPrivacyMode.private,
                  ),
              onboardingCompleted: settings.onboardingCompleted,
            ),
      dayLogs: [
        for (final r in days)
          CycleDayLog(
            id: r.id,
            date: r.date,
            flowLevel: FlowLevel.tryFromValue(r.flowLevel),
            painLevel: r.painLevel,
            note: r.note,
            createdAt: r.createdAt,
            updatedAt: r.updatedAt,
          ),
      ],
      symptomLogs: [
        for (final r in symptoms)
          SymptomLog(
            id: r.id,
            date: r.date,
            symptomId: r.symptomId,
            severity: r.severity,
            note: r.note,
          ),
      ],
    );
  }

  RestorePreview preview(DataSnapshot incoming, DataSnapshot device) {
    final deviceByDay = {for (final l in device.dayLogs) l.date: l};
    final backupDates = {for (final l in incoming.dayLogs) l.date};
    var newDays = 0, newer = 0, kept = 0, identical = 0;
    for (final b in incoming.dayLogs) {
      final d = deviceByDay[b.date];
      if (d == null) {
        newDays++;
      } else if (_sameContent(b, d)) {
        identical++;
      } else if (b.updatedAt.isAfter(d.updatedAt)) {
        newer++;
      } else {
        kept++;
      }
    }
    // A record compares every field by value (a missing note never equals
    // the text "null").
    (String, DateTime, String, int, String?) symptomKey(SymptomLog s) =>
        (s.id, s.date, s.symptomId, s.severity, s.note);
    String slot(SymptomLog s) =>
        '${DateUtilsLocal.dateOnly(s.date).toIso8601String()}|${s.symptomId}';
    final deviceSlots = {for (final s in device.symptomLogs) slot(s)};
    final deviceSymptomIds = {for (final s in device.symptomLogs) s.id};
    final backupSymptomIds = {for (final s in incoming.symptomLogs) s.id};
    final deviceSymptoms = {for (final s in device.symptomLogs) symptomKey(s)};
    final backupSymptoms = {
      for (final s in incoming.symptomLogs) symptomKey(s),
    };
    final deviceEmpty = device.dayLogs.isEmpty && device.symptomLogs.isEmpty;
    final onboardingGained =
        incoming.settings.onboardingCompleted &&
        !device.settings.onboardingCompleted;
    final privacyDiffers =
        incoming.settings.notificationPrivacyMode !=
        device.settings.notificationPrivacyMode;
    return RestorePreview(
      // Merge treats the same symptom on the same day as one, whatever its id.
      newSymptoms: {
        for (final s in incoming.symptomLogs)
          // Same rule as merge: only the day and kind decide, so an id that
          // happens to be reused for another day still counts as new.
          if (!deviceSlots.contains(slot(s))) slot(s),
      }.length,
      deviceOnlySymptoms: device.symptomLogs
          .where((s) => !backupSymptomIds.contains(s.id))
          .length,
      changedSymptoms: incoming.symptomLogs
          .where(
            (s) =>
                deviceSymptomIds.contains(s.id) &&
                !deviceSymptoms.contains(symptomKey(s)),
          )
          .length,
      onboardingGained: onboardingGained,
      mergeTakesPrivacy: deviceEmpty && privacyDiffers,
      mergeKeepsDevicePrivacy: !deviceEmpty && privacyDiffers,
      symptomsDiffer:
          deviceSymptoms.length != backupSymptoms.length ||
          !deviceSymptoms.containsAll(backupSymptoms),
      mergeChangesSettings: onboardingGained || (deviceEmpty && privacyDiffers),
      replaceChangesSettings: onboardingGained || privacyDiffers,
      setupKeptDespiteBackup:
          device.settings.onboardingCompleted &&
          !incoming.settings.onboardingCompleted,
      backupDays: incoming.dayLogs.length,
      deviceDays: device.dayLogs.length,
      newDays: newDays,
      newerInBackup: newer,
      keptOnDevice: kept,
      identicalDays: identical,
      deviceOnlyDays: device.dayLogs
          .where((l) => !backupDates.contains(l.date))
          .length,
    );
  }

  /// The id [apply] recorded for the last restore that committed.
  Future<String?> committedRestoreId() async =>
      (await _db.settingsDao.readSingleton())?.committedRestoreId;

  /// Applies [incoming] in one transaction. [restoreId] is recorded in the
  /// same transaction (null clears it), so it changes if and only if the
  /// restore committed. With [exactSettings] (used by undo) settings are
  /// put back exactly, including an unfinished onboarding.
  Future<RestoreResult> apply(
    DataSnapshot incoming,
    RestoreMode mode, {
    String? restoreId,
    bool exactSettings = false,
  }) {
    return _db.transaction(() async {
      final device = await readSnapshot();
      var changed = 0;

      if (mode == RestoreMode.replace) {
        await _db.delete(_db.cycleDayLogs).go();
        await _db.delete(_db.symptomLogs).go();
        for (final l in incoming.dayLogs) {
          await _insertDay(l);
        }
        // One symptom per day and kind: an older duplicate is not restored.
        final seen = <String>{};
        for (final s in incoming.symptomLogs) {
          final key =
              '${DateUtilsLocal.dateOnly(s.date).toIso8601String()}|${s.symptomId}';
          // An undo must put back every row exactly, duplicates included.
          if (exactSettings || seen.add(key)) await _insertSymptom(s);
        }
        changed = incoming.dayLogs.length;
        await _db.settingsDao.upsertSingleton(
          SettingsKvCompanion(
            notificationPrivacyMode: Value(
              incoming.settings.notificationPrivacyMode.name,
            ),
            // Never send someone back through onboarding after a restore.
            onboardingCompleted: Value(
              incoming.settings.onboardingCompleted ||
                  (!exactSettings && device.settings.onboardingCompleted),
            ),
          ),
        );
      } else {
        final deviceByDay = {for (final l in device.dayLogs) l.date: l};
        final usedIds = {for (final l in device.dayLogs) l.id};
        for (final b in incoming.dayLogs) {
          final d = deviceByDay[b.date];
          if (d != null &&
              (_sameContent(b, d) || !b.updatedAt.isAfter(d.updatedAt))) {
            continue;
          }
          if (d != null) {
            await (_db.delete(
              _db.cycleDayLogs,
            )..where((t) => t.id.equals(d.id))).go();
            usedIds.remove(d.id);
          }
          // A backup from another install could reuse an id for a different
          // day; give it a fresh one rather than failing the restore.
          final id = usedIds.contains(b.id) ? _uuid.v4() : b.id;
          usedIds.add(id);
          await _insertDay(_withId(b, id));
          changed++;
        }
        // A symptom is one per day and kind. If the phone already has it
        // (even under another id), keep the phone's severity and only fill
        // in a note the phone lacks, so nothing is duplicated or lost.
        final symptomIds = {for (final s in device.symptomLogs) s.id};
        final bySlot = {
          for (final s in device.symptomLogs)
            '${DateUtilsLocal.dateOnly(s.date).toIso8601String()}|${s.symptomId}':
                s,
        };
        for (final s in incoming.symptomLogs) {
          final slot =
              '${DateUtilsLocal.dateOnly(s.date).toIso8601String()}|${s.symptomId}';
          final existing = bySlot[slot];
          if (existing != null) {
            if ((existing.note ?? '').isEmpty && (s.note ?? '').isNotEmpty) {
              await (_db.update(_db.symptomLogs)
                    ..where((t) => t.id.equals(existing.id)))
                  .write(SymptomLogsCompanion(note: Value(s.note)));
            }
            continue;
          }
          // An id reused for a different day or symptom gets a fresh one
          // rather than dropping the record.
          final id = symptomIds.contains(s.id) ? _uuid.v4() : s.id;
          symptomIds.add(id);
          final stored = SymptomLog(
            id: id,
            date: s.date,
            symptomId: s.symptomId,
            severity: s.severity,
            note: s.note,
          );
          await _insertSymptom(stored);
          bySlot[slot] = stored;
        }
        // An empty phone (new, or just after "Delete all data") has nothing
        // to protect, so it takes the backup's settings too. Either way a
        // restore never sends someone back through onboarding.
        final deviceEmpty =
            device.dayLogs.isEmpty && device.symptomLogs.isEmpty;
        await _db.settingsDao.upsertSingleton(
          SettingsKvCompanion(
            notificationPrivacyMode: Value(
              (deviceEmpty ? incoming.settings : device.settings)
                  .notificationPrivacyMode
                  .name,
            ),
            onboardingCompleted: Value(
              incoming.settings.onboardingCompleted ||
                  device.settings.onboardingCompleted,
            ),
          ),
        );
      }

      // Always written: an undo (no id) clears it, so its copy can never be
      // used a second time.
      await _db.settingsDao.upsertSingleton(
        SettingsKvCompanion(committedRestoreId: Value(restoreId)),
      );

      final daysAfter = await _db.cycleDayLogs.count().getSingle();
      if (mode == RestoreMode.replace && daysAfter != incoming.dayLogs.length) {
        // Abort: the transaction rolls back and the device is unchanged.
        throw StateError('restore verification failed');
      }
      return RestoreResult(daysAfter: daysAfter, changedDays: changed);
    });
  }

  Future<void> _insertDay(CycleDayLog l) => _db
      .into(_db.cycleDayLogs)
      .insert(
        CycleDayLogsCompanion.insert(
          id: l.id,
          date: l.date,
          flowLevel: Value(l.flowLevel?.value),
          painLevel: Value(l.painLevel),
          note: Value(l.note),
          createdAt: l.createdAt,
          updatedAt: l.updatedAt,
        ),
      );

  Future<void> _insertSymptom(SymptomLog s) => _db
      .into(_db.symptomLogs)
      .insert(
        SymptomLogsCompanion.insert(
          id: s.id,
          date: s.date,
          symptomId: s.symptomId,
          severity: s.severity,
          note: Value(s.note),
        ),
      );

  static CycleDayLog _withId(CycleDayLog l, String id) => CycleDayLog(
    id: id,
    date: l.date,
    flowLevel: l.flowLevel,
    painLevel: l.painLevel,
    note: l.note,
    createdAt: l.createdAt,
    updatedAt: l.updatedAt,
  );

  static bool _sameContent(CycleDayLog a, CycleDayLog b) =>
      a.flowLevel == b.flowLevel &&
      a.painLevel == b.painLevel &&
      a.note == b.note;
}
