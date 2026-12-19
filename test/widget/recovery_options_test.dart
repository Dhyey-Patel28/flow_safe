import 'dart:io';

import 'package:drift/drift.dart' show LazyDatabase, driftRuntimeOptions;
import 'package:flow_safe/app/app.dart';
import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/services/security/app_lock_service.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/local_db/database_encryption.dart';
import 'package:flow_safe/data/local_db/database_location.dart';
import 'package:flow_safe/services/recovery/recovery_service.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flutter/material.dart';

import '../_fake_reminders.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Keeps letting real file IO run until [done] holds (or gives up).
Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 60 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory root;
  late Directory data;
  late Directory old;

  setUp(() {
    root = Directory.systemTemp.createTempSync('flowsafe_recovery_ui');
    data = Directory(p.join(root.path, 'data'))..createSync();
    old = Directory(p.join(root.path, 'docs'))..createSync();
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<void> pumpWith(WidgetTester tester, Object error) async {
    final db = AppDatabase.forTesting(LazyDatabase(() async => throw error));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appLockStoreProvider.overrideWithValue(InMemoryAppLockStore()),
          reminderServiceProvider.overrideWithValue(FakeReminderService()),
          databaseProvider.overrideWithValue(db),
          deviceKeyStoreProvider.overrideWithValue(InMemoryDeviceKeyStore()),
          recoveryServiceProvider.overrideWithValue(
            RecoveryService(
              dataDirectory: () async => data,
              legacyDirectory: () async => old,
            ),
          ),
        ],
        child: const PrivateCycleApp(),
      ),
    );
    await _settle(tester);
  }

  testWidgets(
    'leftover-file errors offer recovery options; key errors do not',
    (tester) async {
      await pumpWith(tester, const DatabaseMigrationException('relocate'));
      expect(find.text('Recovery options'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    },
  );

  testWidgets('a key problem does not get recovery options', (tester) async {
    await pumpWith(tester, const DatabaseKeyRejectedException());
    expect(find.text('Recovery options'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('shows names and sizes only, and moving aside deletes nothing', (
    tester,
  ) async {
    File(p.join(old.path, '$dbFileName-wal')).writeAsStringSync('secret-wal');
    File(p.join(data.path, '$dbFileName.encrypting')).writeAsStringSync('c');
    await pumpWith(tester, const DatabaseMigrationException('relocate'));

    await tester.tap(find.text('Recovery options'));
    await _until(
      tester,
      () => find.textContaining('$dbFileName-wal').evaluate().isNotEmpty,
    );
    expect(find.textContaining('$dbFileName-wal (10 B)'), findsOneWidget);
    expect(find.textContaining('secret-wal'), findsNothing);

    await tester.ensureVisible(find.text('Start with empty records'));
    await tester.tap(find.text('Start with empty records'));
    await tester.pumpAndSettle();
    expect(find.text('Start with empty records?'), findsOneWidget);
    // Cancel changes nothing.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(File(p.join(old.path, '$dbFileName-wal')).existsSync(), isTrue);

    await tester.tap(find.text('Start with empty records'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(TextButton, 'Start with empty records'),
    );
    await _until(
      tester,
      () => !File(p.join(old.path, '$dbFileName-wal')).existsSync(),
    );
    await _settle(tester);

    expect(File(p.join(old.path, '$dbFileName-wal')).existsSync(), isFalse);
    final kept = data.listSync().whereType<Directory>().single;
    expect(
      File(
        p.join(kept.path, 'old-folder', '$dbFileName-wal'),
      ).readAsStringSync(),
      'secret-wal',
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
