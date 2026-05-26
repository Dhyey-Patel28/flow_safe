import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/settings_kv.dart';

part 'settings_dao.g.dart';

@DriftAccessor(tables: [SettingsKv])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.db);

  static const _singletonId = 1;

  Stream<SettingsKvRow?> watchSingleton() {
    return (select(
      settingsKv,
    )..where((t) => t.id.equals(_singletonId))).watchSingleOrNull();
  }

  Future<SettingsKvRow?> readSingleton() {
    return (select(
      settingsKv,
    )..where((t) => t.id.equals(_singletonId))).getSingleOrNull();
  }

  Future<void> upsertSingleton(SettingsKvCompanion entry) {
    return into(
      settingsKv,
    ).insertOnConflictUpdate(entry.copyWith(id: const Value(_singletonId)));
  }
}
