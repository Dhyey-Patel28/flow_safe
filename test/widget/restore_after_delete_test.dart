import 'dart:io';

import 'package:drift/native.dart';
import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/app/router.dart';
import 'package:flow_safe/app/theme.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/repositories_memory/in_memory_cycle_log_repository.dart';
import 'package:flow_safe/data/repositories_memory/in_memory_settings_repository.dart';
import 'package:flow_safe/data/repositories_memory/in_memory_symptom_repository.dart';
import 'package:flow_safe/services/backup/backup_service.dart';
import 'package:flow_safe/services/backup/data_transfer_service.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// After "Delete all data" the app is back at onboarding. Restoring a
/// backup must be possible from there without completing onboarding.
void main() {
  testWidgets('restore is reachable from the welcome screen after deletion', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final dir = Directory.systemTemp.createTempSync('flowsafe_router');
    final settings = InMemorySettingsRepository(); // onboarding not completed
    final logs = InMemoryCycleLogRepository();
    final symptoms = InMemorySymptomRepository();
    addTearDown(() async {
      await settings.dispose();
      await logs.dispose();
      await symptoms.dispose();
      await db.close();
      dir.deleteSync(recursive: true);
    });

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        settingsRepositoryProvider.overrideWithValue(settings),
        cycleLogRepositoryProvider.overrideWithValue(logs),
        symptomRepositoryProvider.overrideWithValue(symptoms),
        backupServiceProvider.overrideWithValue(
          BackupService(
            transfer: DataTransferService(db),
            keyStore: InMemoryDeviceKeyStore.withKey(),
            dataDirectory: () async => dir,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            theme: PrivateCycleTheme.light(),
            routerConfig: ref.watch(routerProvider),
          ),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pumpAndSettle();
    }

    expect(find.text('Restore from a backup'), findsOneWidget);
    await tester.tap(find.text('Restore from a backup'));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pumpAndSettle();
    }
    // The restore screen opened and was not redirected back to onboarding.
    expect(find.text('Choose backup file'), findsOneWidget);

    // A restore marks onboarding as done. The restore screen must stay put
    // so the person sees "Restore complete" and can still undo.
    final before = await settings.read();
    await settings.update(before.copyWith(onboardingCompleted: true));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pumpAndSettle();
    }
    expect(find.text('Choose backup file'), findsOneWidget);
    await settings.update(before);
    await tester.pumpAndSettle();

    // Other screens still require onboarding first.
    container.read(routerProvider).go('/today');
    await tester.pumpAndSettle();
    expect(find.text('Choose backup file'), findsNothing);
    expect(find.text('Restore from a backup'), findsOneWidget);
  });
}
