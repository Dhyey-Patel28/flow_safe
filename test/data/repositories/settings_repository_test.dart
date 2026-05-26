import 'package:drift/native.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/models/app_settings.dart';
import 'package:flow_safe/data/repositories/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftSettingsRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = DriftSettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('reads default settings when nothing has been stored', () async {
    final settings = await repo.read();
    expect(settings.appLockEnabled, isFalse);
    expect(settings.onboardingCompleted, isFalse);
    expect(settings.simpleModeEnabled, isTrue);
    expect(settings.notificationPrivacyMode, NotificationPrivacyMode.private);
  });

  test('round-trips onboardingCompleted across an update', () async {
    final initial = await repo.read();
    expect(initial.onboardingCompleted, isFalse);

    await repo.update(initial.copyWith(onboardingCompleted: true));

    final after = await repo.read();
    expect(after.onboardingCompleted, isTrue);
  });

  test('round-trips multiple toggles in one update', () async {
    final initial = await repo.read();
    final next = initial.copyWith(
      appLockEnabled: true,
      privateSessionModeEnabled: true,
      localBackupEnabled: true,
      onboardingCompleted: true,
    );

    await repo.update(next);
    final read = await repo.read();

    expect(read.appLockEnabled, isTrue);
    expect(read.privateSessionModeEnabled, isTrue);
    expect(read.localBackupEnabled, isTrue);
    expect(read.onboardingCompleted, isTrue);
  });

  test('watch emits the current value and any subsequent updates', () async {
    final emissions = <AppSettings>[];
    final sub = repo.watch().listen(emissions.add);

    await Future<void>.delayed(const Duration(milliseconds: 30));
    await repo.update(
      const AppSettings(onboardingCompleted: true, appLockEnabled: true),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));

    await sub.cancel();

    expect(emissions, isNotEmpty);
    expect(emissions.first.onboardingCompleted, isFalse);
    expect(emissions.last.onboardingCompleted, isTrue);
    expect(emissions.last.appLockEnabled, isTrue);
  });
}
