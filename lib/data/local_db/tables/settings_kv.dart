import 'package:drift/drift.dart';

/// Single-row settings table. The repository always reads/writes `id = 1`.
/// Column-per-field keeps everything queryable without JSON parsing.
@DataClassName('SettingsKvRow')
class SettingsKv extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  BoolColumn get appLockEnabled =>
      boolean().named('app_lock_enabled').withDefault(const Constant(false))();
  BoolColumn get privateSessionModeEnabled => boolean()
      .named('private_session_mode_enabled')
      .withDefault(const Constant(false))();
  BoolColumn get localBackupEnabled => boolean()
      .named('local_backup_enabled')
      .withDefault(const Constant(false))();
  BoolColumn get simpleModeEnabled => boolean()
      .named('simple_mode_enabled')
      .withDefault(const Constant(true))();
  BoolColumn get fertilityFeaturesEnabled => boolean()
      .named('fertility_features_enabled')
      .withDefault(const Constant(false))();
  TextColumn get notificationPrivacyMode => text()
      .named('notification_privacy_mode')
      .withDefault(const Constant('private'))();
  BoolColumn get onboardingCompleted => boolean()
      .named('onboarding_completed')
      .withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
