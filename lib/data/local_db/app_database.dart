import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'daos/cycle_log_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/symptom_dao.dart';
import 'tables/cycle_day_logs.dart';
import 'tables/settings_kv.dart';
import 'tables/symptom_logs.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [CycleDayLogs, SymptomLogs, SettingsKv],
  daos: [CycleLogDao, SymptomDao, SettingsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Constructor used by tests with `NativeDatabase.memory()`.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(settingsKv, settingsKv.onboardingCompleted);
      }
    },
  );

  /// Wipes every table. Used by the (future) "Delete all data" flow and tests.
  Future<void> wipe() async {
    await transaction(() async {
      await delete(cycleDayLogs).go();
      await delete(symptomLogs).go();
      await delete(settingsKv).go();
    });
  }
}

/// Opens the on-disk SQLite database. Encryption is intentionally not enabled
/// here — swapping in SQLCipher later is a single-function change.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'flow_safe.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
