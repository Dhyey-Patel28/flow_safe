import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flow_safe/app/app.dart';
import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/services/security/app_lock_service.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/models/app_settings.dart';
import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/repositories/cycle_log_repository.dart';
import 'package:flow_safe/data/repositories/settings_repository.dart';
import 'package:flow_safe/services/backup/backup_codec.dart';
import 'package:flow_safe/services/backup/backup_service.dart';
import 'package:flow_safe/services/backup/data_transfer_service.dart';
import 'package:flow_safe/services/backup/user_file_access.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _PickBackup implements UserFileAccess {
  _PickBackup(this.file);

  final Uint8List file;

  @override
  Future<Uint8List?> pickOne() async => file;

  @override
  Future<bool> save(String suggestedName, Uint8List bytes) async => true;
}

/// The whole journey after "Delete all data": Welcome → restore →
/// "Restore complete" stays visible → Back goes to Today, not onboarding.
void main() {
  Future<void> restoreFromWelcome(
    WidgetTester tester, {
    required bool backupFinishedOnboarding,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final dir = Directory.systemTemp.createTempSync('flowsafe_welcome');
    final backups = BackupService(
      transfer: DataTransferService(db),
      keyStore: InMemoryDeviceKeyStore.withKey(),
      dataDirectory: () async => dir,
      codec: const BackupCodec(
        kdfParams: KdfParams(memoryKiB: 8192, passes: 1, lanes: 1),
      ),
    );
    late Uint8List file;
    await tester.runAsync(() async {
      for (var d = 1; d <= 3; d++) {
        await DriftCycleLogRepository(db).upsert(
          CycleDayLog(
            id: 'id-$d',
            date: DateTime(2026, 3, d),
            flowLevel: FlowLevel.medium,
            createdAt: DateTime(2026, 3, d),
            updatedAt: DateTime(2026, 3, d),
          ),
        );
      }
      await DriftSettingsRepository(
        db,
      ).update(AppSettings(onboardingCompleted: backupFinishedOnboarding));
      file = await backups.exportEncrypted('a long passphrase');
      await db.wipe(); // as after "Delete all data"
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appLockStoreProvider.overrideWithValue(InMemoryAppLockStore()),
          databaseProvider.overrideWithValue(db),
          deviceKeyStoreProvider.overrideWithValue(
            InMemoryDeviceKeyStore.withKey(),
          ),
          backupServiceProvider.overrideWithValue(backups),
          userFileAccessProvider.overrideWithValue(_PickBackup(file)),
        ],
        child: const PrivateCycleApp(),
      ),
    );

    /// Lets real I/O and frames run until [f] is on screen (or 30 s).
    Future<void> waitFor(Finder f) async {
      for (var i = 0; i < 300 && f.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(f, findsWidgets);
    }

    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    await waitFor(find.text('Restore from a backup'));
    // The app lock's first check must finish before taps can reach the app.
    await settle();
    await tester.tap(find.text('Restore from a backup'));
    await waitFor(find.text('Choose backup file'));
    await tester.tap(find.text('Choose backup file'));
    await waitFor(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'a long passphrase');
    await tester.pump();
    await tester.tap(find.text('Open backup'));
    final add = find.widgetWithText(FilledButton, 'Add to my data');
    await waitFor(find.text('How should it be restored?'));
    await tester.scrollUntilVisible(
      add,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(add);
    await waitFor(find.text('Undo this restore'));
    expect(find.text('Restore complete'), findsOneWidget);

    // System Back behaves like Done: Today if the backup finished
    // onboarding, otherwise back to Welcome (and no loop either way).
    await tester.binding.handlePopRoute();
    await settle();
    expect(find.text('Restore complete'), findsNothing);
    expect(
      find.text('Get started'),
      backupFinishedOnboarding ? findsNothing : findsOneWidget,
    );
    expect(
      await tester.runAsync(() => db.select(db.cycleDayLogs).get()),
      hasLength(3),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await db.close();
    dir.deleteSync(recursive: true);
  }

  testWidgets('from Welcome, Back after a restore goes to Today', (t) async {
    await restoreFromWelcome(t, backupFinishedOnboarding: true);
  });

  testWidgets('from Welcome, a backup without finished onboarding returns '
      'to Welcome', (t) async {
    await restoreFromWelcome(t, backupFinishedOnboarding: false);
  });
}
