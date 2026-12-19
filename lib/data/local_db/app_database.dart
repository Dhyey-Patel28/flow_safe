import '../../services/security/app_lock_service.dart';
import 'dart:async';

import 'package:drift/drift.dart';

import 'converters.dart';
import 'daos/cycle_log_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/symptom_dao.dart';
import '../../services/security/secure_key_service.dart';
import 'database_location.dart';
import 'date_utils_local.dart';
import 'tables/cycle_day_logs.dart';
import 'tables/settings_kv.dart';
import 'tables/symptom_logs.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [CycleDayLogs, SymptomLogs, SettingsKv],
  daos: [CycleLogDao, SymptomDao, SettingsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(
    DeviceKeyStore keyStore, {
    AppLockStore? appLock,
    Future<void> Function()? onResumedDeletion,
  }) : super(
         openFlowSafeDatabase(
           keyStore,
           appLock: appLock,
           onResumedDeletion: onResumedDeletion,
         ),
       );

  /// Constructor used by tests with `NativeDatabase.memory()`.
  AppDatabase.forTesting(super.executor);

  /// v1: initial schema.
  /// v2: `settings_kv.onboarding_completed`.
  /// v3: calendar days stored as `YYYY-MM-DD` text, nullable flow level,
  ///     settings for unbuilt features dropped.
  /// v4: `settings_kv.committed_restore_id` (crash-safe restore undo).
  ///
  /// Every bump needs a schema dump in `drift_schemas/` and a test in
  /// `test/drift/migration_test.dart`.
  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    // Drift records the new version only after this callback, outside any
    // transaction. Everything, including the version number, happens in one
    // transaction here, so an interrupted upgrade leaves the old database
    // exactly as it was and simply runs again on the next launch.
    onUpgrade: (m, from, to) => transaction(() async {
      if (from < 2) {
        await m.addColumn(settingsKv, settingsKv.onboardingCompleted);
      }
      if (from < 3) {
        await _migrateToV3(m);
      }
      // The v3 rebuild already creates the v4 settings table.
      if (from == 3 &&
          !await _hasColumn('settings_kv', 'committed_restore_id')) {
        await m.addColumn(settingsKv, settingsKv.committedRestoreId);
      }
      await customStatement('PRAGMA user_version = $to');
    }),
    beforeOpen: (details) async {
      // Overwrite deleted content with zeros instead of leaving it in free
      // pages, and keep temporary tables/indices in memory rather than in
      // temp files on disk.
      await customStatement('PRAGMA secure_delete = ON');
      await customStatement('PRAGMA temp_store = MEMORY');
    },
  );

  /// Rebuilds the day-keyed tables with text dates. SQLite cannot change a
  /// column's type in place, and the legacy values need Dart-side time-zone
  /// handling, so rows are read, the tables recreated, and rows rewritten.
  Future<void> _migrateToV3(Migrator m) async {
    final oldLogs = await customSelect(
      'SELECT id, date, flow_level, pain_level, note, created_at, updated_at '
      'FROM cycle_day_logs',
    ).get();
    final oldSymptoms = await customSelect(
      'SELECT id, date, symptom_id, severity, note FROM symptom_logs',
    ).get();

    // Two legacy instants can round to the same calendar day (for example
    // after a time-zone change). Keep the most recently edited one.
    final logsByDay = <String, QueryRow>{};
    for (final row in oldLogs) {
      final day = DateUtilsLocal.toIsoDate(
        _legacyDay(row.data['date'] as Object),
      );
      final existing = logsByDay[day];
      if (existing == null ||
          row.read<int>('updated_at') > existing.read<int>('updated_at')) {
        logsByDay[day] = row;
      }
    }

    await customStatement('DROP INDEX IF EXISTS symptom_logs_date_idx');
    await customStatement('DROP TABLE cycle_day_logs');
    await customStatement('DROP TABLE symptom_logs');
    await m.createTable(cycleDayLogs);
    await m.createTable(symptomLogs);
    await m.createIndex(symptomLogsDateIdx);

    for (final entry in logsByDay.entries) {
      final row = entry.value;
      await into(cycleDayLogs).insert(
        CycleDayLogsCompanion.insert(
          id: row.read<String>('id'),
          date: DateUtilsLocal.fromIsoDate(entry.key),
          flowLevel: Value(row.read<String?>('flow_level')),
          painLevel: Value(row.read<int?>('pain_level')),
          note: Value(row.read<String?>('note')),
          createdAt: _legacyInstant(row.read<int>('created_at')),
          updatedAt: _legacyInstant(row.read<int>('updated_at')),
        ),
      );
    }
    for (final row in oldSymptoms) {
      await into(symptomLogs).insert(
        SymptomLogsCompanion.insert(
          id: row.read<String>('id'),
          date: _legacyDay(row.data['date'] as Object),
          symptomId: row.read<String>('symptom_id'),
          severity: row.read<int>('severity'),
          note: Value(row.read<String?>('note')),
        ),
      );
    }

    // Copies the columns that still exist, drops the rest and adds the
    // columns that are new since v2.
    await m.alterTable(
      TableMigration(settingsKv, newColumns: [settingsKv.committedRestoreId]),
    );
  }

  Future<bool> _hasColumn(String table, String column) async {
    final rows = await customSelect('PRAGMA table_info($table)').get();
    return rows.any((r) => r.read<String>('name') == column);
  }

  /// Drift stored v2 `DateTime` columns as Unix seconds.
  static DateTime _legacyInstant(int seconds) =>
      DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

  static DateTime _legacyDay(Object value) {
    if (value is int) return DateUtilsLocal.fromLegacyUnixSeconds(value);
    // Defensive: a text value would already be a calendar date.
    return DateUtilsLocal.fromIsoDate(value.toString().substring(0, 10));
  }

  /// Closes the connection to the database file and waits until it is
  /// really closed, even while screens are still listening to queries.
  ///
  /// Drift's [close] waits for every query stream to finish closing, and
  /// Riverpod pauses the streams of screens that are not visible; a paused
  /// stream never finishes, so [close] can wait forever. This closes the
  /// connection first, then lets the streams wind down in the background.
  Future<void> closeConnection() async {
    await executor.close();
    unawaited(close().catchError((Object _) {}));
  }

  /// Wipes every table, then compacts the file so deleted pages do not
  /// linger. `secure_delete` (set in `beforeOpen`) zeroes freed pages too.
  Future<void> wipe() async {
    await transaction(() async {
      await delete(cycleDayLogs).go();
      await delete(symptomLogs).go();
      await delete(settingsKv).go();
    });
    await customStatement('VACUUM');
  }
}
