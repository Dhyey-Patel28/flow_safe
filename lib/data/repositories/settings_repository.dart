import 'package:drift/drift.dart' show Value;

import '../local_db/app_database.dart';
import '../models/app_settings.dart';

abstract class SettingsRepository {
  /// Emits the current settings, seeded from defaults if no row exists yet.
  Stream<AppSettings> watch();

  Future<AppSettings> read();

  Future<void> update(AppSettings settings);
}

class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<AppSettings> watch() {
    return _db.settingsDao.watchSingleton().map(_mapNullable);
  }

  @override
  Future<AppSettings> read() async {
    final row = await _db.settingsDao.readSingleton();
    return _mapNullable(row);
  }

  @override
  Future<void> update(AppSettings settings) {
    return _db.settingsDao.upsertSingleton(
      SettingsKvCompanion(
        notificationPrivacyMode: Value(settings.notificationPrivacyMode.name),
        onboardingCompleted: Value(settings.onboardingCompleted),
      ),
    );
  }

  static AppSettings _mapNullable(SettingsKvRow? row) {
    if (row == null) return const AppSettings();
    return AppSettings(
      notificationPrivacyMode: NotificationPrivacyMode.values.firstWhere(
        (m) => m.name == row.notificationPrivacyMode,
        orElse: () => NotificationPrivacyMode.private,
      ),
      onboardingCompleted: row.onboardingCompleted,
    );
  }
}
