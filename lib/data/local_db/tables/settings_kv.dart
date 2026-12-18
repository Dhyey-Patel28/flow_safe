import 'package:drift/drift.dart';

/// Single-row settings table. The repository always reads/writes `id = 1`.
/// Column-per-field keeps everything queryable without JSON parsing.
///
/// Only settings that actually change behaviour live here. Toggles for
/// unbuilt features were dropped in schema v3 so a stored `true` can never
/// imply a protection the app does not provide.
@DataClassName('SettingsKvRow')
class SettingsKv extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get notificationPrivacyMode => text()
      .named('notification_privacy_mode')
      .withDefault(const Constant('private'))();
  BoolColumn get onboardingCompleted => boolean()
      .named('onboarding_completed')
      .withDefault(const Constant(false))();

  /// Id of the last restore whose transaction committed. Written inside the
  /// restore transaction, so after a crash FlowSafe can tell whether a
  /// pending undo copy belongs to a restore that really happened. Not a
  /// setting and never exported.
  TextColumn get committedRestoreId =>
      text().named('committed_restore_id').nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
