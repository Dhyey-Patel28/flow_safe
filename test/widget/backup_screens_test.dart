import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/app/theme.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/repositories/cycle_log_repository.dart';
import 'package:flow_safe/features/my_data/presentation/export_screen.dart';
import 'package:flow_safe/features/my_data/presentation/import_screen.dart';
import 'package:flow_safe/services/backup/backup_codec.dart';
import 'package:flow_safe/services/backup/backup_service.dart';
import 'package:flow_safe/services/backup/data_transfer_service.dart';
import 'package:flow_safe/services/backup/user_file_access.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeFiles implements UserFileAccess {
  Uint8List? toPick;
  final saved = <String, Uint8List>{};

  @override
  Future<Uint8List?> pickOne() async => toPick;

  @override
  Future<bool> save(String suggestedName, Uint8List bytes) async {
    saved[suggestedName] = bytes;
    return true;
  }
}

class _BrokenUndoCheck extends BackupService {
  _BrokenUndoCheck(AppDatabase db, Directory dir)
    : super(
        transfer: DataTransferService(db),
        keyStore: InMemoryDeviceKeyStore.withKey(),
        dataDirectory: () async => dir,
      );

  @override
  Future<DateTime?> undoExpiresAt() async =>
      throw const FileSystemException('rename failed');
}

void main() {
  late AppDatabase db;
  late Directory dir;
  late _FakeFiles files;
  late BackupService backups;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('flowsafe_widget');
    files = _FakeFiles();
    backups = BackupService(
      transfer: DataTransferService(db),
      keyStore: InMemoryDeviceKeyStore.withKey(),
      dataDirectory: () async => dir,
      codec: const BackupCodec(
        kdfParams: KdfParams(memoryKiB: 8192, passes: 1, lanes: 1),
      ),
    );
    final repo = DriftCycleLogRepository(db);
    for (var d = 1; d <= 5; d++) {
      await repo.upsert(
        CycleDayLog(
          id: 'id-$d',
          date: DateTime(2026, 3, d),
          flowLevel: FlowLevel.medium,
          createdAt: DateTime(2026, 3, d),
          updatedAt: DateTime(2026, 3, d),
        ),
      );
    }
  });

  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  Widget app(Widget home) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      backupServiceProvider.overrideWithValue(backups),
      userFileAccessProvider.overrideWithValue(files),
    ],
    child: MaterialApp(theme: PrivateCycleTheme.light(), home: home),
  );

  /// Unmounts the app so Drift's stream clean-up timers run inside the test.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 80; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
  }

  testWidgets('restore journey: wrong password, preview, replace, undo', (
    tester,
  ) async {
    late Uint8List file;
    await tester.runAsync(() async {
      file = await backups.exportEncrypted('a long passphrase');
      // Change the device after the backup: delete two days.
      await db.customStatement(
        "DELETE FROM cycle_day_logs WHERE id IN ('id-4','id-5')",
      );
    });
    files.toPick = file;

    await tester.pumpWidget(app(const ImportScreen()));
    await settle(tester);
    await tester.tap(find.text('Choose backup file'));
    await settle(tester);
    expect(find.text('Enter the backup password'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'not the password');
    await tester.pump();
    await tester.tap(find.text('Open backup'));
    await settle(tester);
    expect(
      find.textContaining('That password did not open this backup'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'a long passphrase');
    await tester.pump();
    await tester.tap(find.text('Open backup'));
    await settle(tester);
    expect(find.text('5 logged days'), findsOneWidget);
    expect(find.textContaining('Adds 2 days you don\'t have'), findsOneWidget);

    await tester.tap(find.text('Replace everything'));
    await tester.pump();
    await tester.ensureVisible(find.text('Replace my data'));
    await tester.tap(find.text('Replace my data'));
    await tester.pumpAndSettle();
    expect(find.text('Replace everything?'), findsOneWidget);
    await tester.tap(find.text('Replace'));
    await settle(tester);
    expect(find.text('Restore complete'), findsOneWidget);
    expect(
      find.textContaining('This phone now has 5 logged days.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Undo this restore'));
    await settle(tester);
    late int count;
    await tester.runAsync(
      () async => count = await db.cycleDayLogs.count().getSingle(),
    );
    expect(count, 3);
    await unmount(tester);
  });

  testWidgets('a failed undo check is explained, not silently hidden', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          backupServiceProvider.overrideWithValue(_BrokenUndoCheck(db, dir)),
          userFileAccessProvider.overrideWithValue(files),
        ],
        child: MaterialApp(
          theme: PrivateCycleTheme.light(),
          home: const ImportScreen(),
        ),
      ),
    );
    await settle(tester);
    expect(
      find.textContaining('couldn\'t check its undo copy'),
      findsOneWidget,
    );
    expect(find.text('Undo last restore'), findsNothing);
    await unmount(tester);
  });

  testWidgets('a file that is not a backup is refused before any password', (
    tester,
  ) async {
    files.toPick = Uint8List.fromList('date,flow\n2026-01-01,heavy'.codeUnits);
    await tester.pumpWidget(app(const ImportScreen()));
    await settle(tester);
    await tester.tap(find.text('Choose backup file'));
    await settle(tester);
    expect(
      find.textContaining('This file is not a FlowSafe backup'),
      findsOneWidget,
    );
    expect(find.text('Enter the backup password'), findsNothing);
    await unmount(tester);
  });

  testWidgets('readable exports warn that they are not encrypted', (
    tester,
  ) async {
    await tester.pumpWidget(app(const ExportScreen()));
    await settle(tester);
    await tester.tap(find.text('Spreadsheet (CSV)'));
    await tester.pumpAndSettle();
    expect(find.text('This file won\'t be protected'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(files.saved, isEmpty);

    await tester.tap(find.text('Spreadsheet (CSV)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save anyway'));
    await settle(tester);
    expect(files.saved.keys.single, endsWith('.csv'));
    await unmount(tester);
  });
}
