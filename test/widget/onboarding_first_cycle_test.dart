import 'package:drift/native.dart';
import 'package:flow_safe/app/app.dart';
import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/services/security/app_lock_service.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/repositories/cycle_log_repository.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Onboarding must only record what the person chose: no invented flow
/// level, and nothing saved when they skip.
void main() {
  late AppDatabase db;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> openFirstCyclePage(WidgetTester tester) async {
    // A typical phone screen, so every control is on screen.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appLockStoreProvider.overrideWithValue(InMemoryAppLockStore()),
          databaseProvider.overrideWithValue(db),
          deviceKeyStoreProvider.overrideWithValue(
            InMemoryDeviceKeyStore.withKey(),
          ),
        ],
        child: const PrivateCycleApp(),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Get started'));
    await settle(tester);
    await tester.tap(find.text('Sounds good'));
    await settle(tester);
    await tester.tap(find.text('Choose a start date'));
    await settle(tester);
    await tester.tap(find.text('OK'));
    await settle(tester);
  }

  Future<void> tearDownApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
    await db.close();
  }

  FilledButton primaryButton(WidgetTester tester, String label) =>
      tester.widget<FilledButton>(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(FilledButton),
        ),
      );

  testWidgets('saves the flow level the person chose', (tester) async {
    await openFirstCyclePage(tester);
    expect(find.text('How heavy was it that day?'), findsOneWidget);
    expect(primaryButton(tester, 'Continue').onPressed, isNull);

    await tester.ensureVisible(find.text('Heavy'));
    await tester.tap(find.text('Heavy'));
    await settle(tester);
    await tester.tap(find.text('Looks right'));
    await settle(tester);
    await tester.tap(find.text('Start tracking'));
    await settle(tester);

    final logs = await db.select(db.cycleDayLogs).get();
    expect(logs, hasLength(1));
    expect(logs.single.flowLevel, FlowLevel.heavy.value);
    await tearDownApp(tester);
  });

  testWidgets('Skip saves nothing, even after a date was chosen', (
    tester,
  ) async {
    await openFirstCyclePage(tester);
    await tester.ensureVisible(find.text('Medium'));
    await tester.tap(find.text('Medium'));
    await settle(tester);
    await tester.tap(find.text('Skip'));
    await settle(tester);

    expect(await db.select(db.cycleDayLogs).get(), isEmpty);
    expect((await db.settingsDao.readSingleton())?.onboardingCompleted, isTrue);
    await tearDownApp(tester);
  });

  testWidgets('a day that already has a log (e.g. restored) is kept', (
    tester,
  ) async {
    await openFirstCyclePage(tester);
    final chosen = (await tester.runAsync(
      () => db.select(db.cycleDayLogs).get(),
    ))!;
    expect(chosen, isEmpty);
    // The date picker's default is two weeks ago.
    final now = DateTime.now();
    await tester.runAsync(
      () => DriftCycleLogRepository(db).upsert(
        CycleDayLog(
          id: 'restored',
          date: DateTime(now.year, now.month, now.day - 14),
          flowLevel: FlowLevel.light,
          painLevel: 7,
          note: 'restored note',
          createdAt: now,
          updatedAt: now,
        ),
      ),
    );
    await tester.ensureVisible(find.text('Heavy'));
    await tester.tap(find.text('Heavy'));
    await settle(tester);
    await tester.tap(find.text('Looks right'));
    await settle(tester);
    await tester.tap(find.text('Start tracking'));
    await settle(tester);

    final logs = (await tester.runAsync(
      () => db.select(db.cycleDayLogs).get(),
    ))!;
    expect(logs, hasLength(1));
    expect(
      (
        logs.single.id,
        logs.single.flowLevel,
        logs.single.painLevel,
        logs.single.note,
      ),
      ('restored', FlowLevel.light.value, 7, 'restored note'),
    );
    expect(find.textContaining('so it was kept as it was'), findsOneWidget);
    await tearDownApp(tester);
  });
}
