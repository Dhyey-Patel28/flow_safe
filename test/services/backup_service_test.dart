import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/local_db/database_encryption.dart';
import 'package:flow_safe/data/models/app_settings.dart';
import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/models/symptom_log.dart';
import 'package:flow_safe/data/repositories/cycle_log_repository.dart';
import 'package:flow_safe/data/repositories/settings_repository.dart';
import 'package:flow_safe/services/backup/backup_codec.dart';
import 'package:flow_safe/services/backup/backup_service.dart';
import 'package:flow_safe/services/backup/csv_export.dart';
import 'package:flow_safe/services/backup/data_snapshot.dart';
import 'package:flow_safe/services/backup/data_transfer_service.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;
  late Directory dataDir;
  late BackupService backups;
  late DataTransferService transfer;
  late DriftCycleLogRepository logs;
  const fastCodec = BackupCodec(
    kdfParams: KdfParams(memoryKiB: 8192, passes: 1, lanes: 1),
  );

  CycleDayLog day(
    int d, {
    FlowLevel? flow = FlowLevel.medium,
    int? pain,
    String? note,
    int editedHour = 8,
    String? id,
  }) {
    final date = DateTime(2026, 3, d);
    return CycleDayLog(
      id: id ?? 'id-$d',
      date: date,
      flowLevel: flow,
      painLevel: pain,
      note: note,
      createdAt: DateTime(2026, 3, d, 8),
      updatedAt: DateTime(2026, 3, d, editedHour),
    );
  }

  Future<List<Map<String, Object?>>> dayRows() async =>
      ((await transfer.readSnapshot()).toJson()['dayLogs'] as List).cast();

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dataDir = Directory.systemTemp.createTempSync('flowsafe_backup_test');
    transfer = DataTransferService(db);
    logs = DriftCycleLogRepository(db);
    backups = BackupService(
      transfer: transfer,
      keyStore: InMemoryDeviceKeyStore.withKey(),
      dataDirectory: () async => dataDir,
      codec: fastCodec,
    );
    await DriftSettingsRepository(db).update(
      const AppSettings(
        onboardingCompleted: true,
        notificationPrivacyMode: NotificationPrivacyMode.helpful,
      ),
    );
    for (final l in [
      day(
        1,
        flow: FlowLevel.heavy,
        pain: 6,
        note: 'cramps, "bad" day\nsecond line',
      ),
      day(2, flow: FlowLevel.veryHeavy),
      day(3, flow: FlowLevel.spotting),
      day(4, flow: null, note: 'note only 🌸'),
      day(5, flow: FlowLevel.none),
    ]) {
      await logs.upsert(l);
    }
  });

  tearDown(() async {
    await db.close();
    dataDir.deleteSync(recursive: true);
  });

  group('full backup and restore journey', () {
    test(
      'back up, change and delete records, restore: every field returns',
      () async {
        final before = await dayRows();
        final file = await backups.exportEncrypted('a long passphrase');

        await logs.deleteForDate(DateTime(2026, 3, 2));
        await logs.upsert(
          day(1, flow: FlowLevel.light, note: 'edited', editedHour: 20),
        );
        await logs.upsert(day(9));
        await DriftSettingsRepository(
          db,
        ).update(const AppSettings(onboardingCompleted: true));

        final incoming = await backups.openBackup(file, 'a long passphrase');
        final preview = await backups.preview(incoming);
        expect(preview.backupDays, 5);
        expect(preview.newDays, 1); // day 2 was deleted
        expect(preview.deviceOnlyDays, 1); // day 9 was added

        await backups.restore(incoming, RestoreMode.replace);
        expect(await dayRows(), before);
        final settings = await DriftSettingsRepository(db).read();
        expect(
          settings.notificationPrivacyMode,
          NotificationPrivacyMode.helpful,
        );
        expect(settings.onboardingCompleted, isTrue);
      },
    );

    test('data survives closing and reopening the database', () async {
      final path = '${dataDir.path}/persist.sqlite';
      final fileDb = AppDatabase.forTesting(NativeDatabase(File(path)));
      final fileTransfer = DataTransferService(fileDb);
      final snapshot = await transfer.readSnapshot();
      await fileTransfer.apply(snapshot, RestoreMode.replace);
      await fileDb.close();

      final reopened = AppDatabase.forTesting(NativeDatabase(File(path)));
      final again = await DataTransferService(reopened).readSnapshot();
      expect(again.toJson()['dayLogs'], snapshot.toJson()['dayLogs']);
      await reopened.close();
    });

    test('importing the same backup twice changes nothing', () async {
      final file = await backups.exportEncrypted('a long passphrase');
      final incoming = await backups.openBackup(file, 'a long passphrase');
      final preview = await backups.preview(incoming);
      expect(preview.mergeChangesNothing, isTrue);
      expect(preview.identicalDays, 5);
      final before = await dayRows();
      final result = await backups.restore(incoming, RestoreMode.merge);
      expect(result.changedDays, 0);
      expect(await dayRows(), before);
    });

    test(
      'merge adds missing days and keeps the most recent edit per day',
      () async {
        final file = await backups.exportEncrypted('a long passphrase');
        await logs.deleteForDate(DateTime(2026, 3, 2)); // backup restores it
        await logs.upsert(
          day(3, flow: FlowLevel.light, editedHour: 23),
        ); // device newer: kept
        await logs.upsert(day(10)); // device only: kept

        final incoming = await backups.openBackup(file, 'a long passphrase');
        final result = await backups.restore(incoming, RestoreMode.merge);
        expect(result.changedDays, 1);
        final rows = await logs.all();
        expect(rows.map((l) => l.date.day), [1, 2, 3, 4, 5, 10]);
        expect(
          rows.firstWhere((l) => l.date.day == 3).flowLevel,
          FlowLevel.light,
        );
      },
    );

    test(
      'adding a backup to an empty phone restores its settings and skips onboarding',
      () async {
        final file = await backups.exportEncrypted('a long passphrase');
        // Simulate "Delete all data": no records, default settings.
        await db.wipe();
        expect(
          (await DriftSettingsRepository(db).read()).onboardingCompleted,
          isFalse,
        );

        final incoming = await backups.openBackup(file, 'a long passphrase');
        await backups.restore(incoming, RestoreMode.merge);

        final settings = await DriftSettingsRepository(db).read();
        expect(
          settings.notificationPrivacyMode,
          NotificationPrivacyMode.helpful,
        );
        expect(settings.onboardingCompleted, isTrue);
        expect(await logs.all(), hasLength(5));
      },
    );

    test(
      'adding to a phone that has data keeps the settings already on that phone',
      () async {
        final file = await backups.exportEncrypted('a long passphrase');
        await DriftSettingsRepository(
          db,
        ).update(const AppSettings(onboardingCompleted: true));
        await backups.restore(
          await backups.openBackup(file, 'a long passphrase'),
          RestoreMode.merge,
        );
        expect(
          (await DriftSettingsRepository(db).read()).notificationPrivacyMode,
          NotificationPrivacyMode.private,
        );
      },
    );

    test('merge never fails on an id reused for a different day', () async {
      final foreign = DataSnapshot(
        exportedAt: DateTime(2026),
        settings: const AppSettings(),
        dayLogs: [day(20, id: 'id-1')],
        symptomLogs: const [],
      );
      await transfer.apply(foreign, RestoreMode.merge);
      final rows = await logs.all();
      expect(rows, hasLength(6));
      expect(rows.where((l) => l.id == 'id-1'), hasLength(1));
    });

    test('undo puts back exactly what was there before the restore', () async {
      final before = await dayRows();
      final empty = DataSnapshot(
        exportedAt: DateTime(2026),
        settings: const AppSettings(),
        dayLogs: const [],
        symptomLogs: const [],
      );
      await backups.restore(empty, RestoreMode.replace);
      expect(await logs.all(), isEmpty);
      expect(await backups.hasUndo(), isTrue);

      await backups.undoLastRestore();
      expect(await dayRows(), before);
      expect(await backups.hasUndo(), isFalse);
    });

    test(
      'the recovery snapshot is encrypted and stays in private storage',
      () async {
        await backups.restore(await transfer.readSnapshot(), RestoreMode.merge);
        final files = dataDir
            .listSync(recursive: true)
            .whereType<File>()
            .toList();
        expect(files, hasLength(1));
        final bytes = files.single.readAsBytesSync();
        expect(ascii.decode(bytes.sublist(0, 8)), 'FLOWSAFE');
        expect(bytes[9], BackupCodec.keySourceDevice);
        final asText = latin1.decode(bytes);
        expect(asText.contains('cramps'), isFalse);
        expect(asText.contains('2026-03-01'), isFalse);
        // It cannot be opened as a normal backup, even with a guessed password.
        expect(
          backups.openBackup(bytes, 'a long passphrase'),
          throwsA(
            isA<BackupException>().having(
              (e) => e.kind,
              'kind',
              BackupErrorKind.otherDevice,
            ),
          ),
        );
      },
    );

    test(
      'a failure mid-restore rolls back and leaves the device unchanged',
      () async {
        final before = await dayRows();
        final broken = DataSnapshot(
          exportedAt: DateTime(2026),
          settings: const AppSettings(),
          // Two entries for one day violate the unique-day rule part way through.
          dayLogs: [
            day(7, id: 'a'),
            day(7, id: 'b'),
          ],
          symptomLogs: const [],
        );
        await expectLater(
          transfer.apply(broken, RestoreMode.replace),
          throwsA(anything),
        );
        expect(await dayRows(), before);
      },
    );

    test('empty database: export, restore and preview all work', () async {
      await db.delete(db.cycleDayLogs).go();
      final file = await backups.exportEncrypted('a long passphrase');
      final incoming = await backups.openBackup(file, 'a long passphrase');
      expect(incoming.isEmpty, isTrue);
      final preview = await backups.preview(incoming);
      expect(preview.backupDays, 0);
      expect(preview.mergeChangesNothing, isTrue);
      await backups.restore(incoming, RestoreMode.replace);
      expect(await logs.all(), isEmpty);
    });
  });

  group('preview reports every change', () {
    test('an older backup of the same days still offers Replace', () async {
      final backup = await transfer.readSnapshot();
      await logs.upsert(() {
        final f = backup.dayLogs.first;
        return CycleDayLog(
          id: f.id,
          date: f.date,
          flowLevel: f.flowLevel,
          painLevel: 9,
          note: f.note,
          createdAt: f.createdAt,
          updatedAt: DateTime(2026, 5, 1),
        );
      }());
      final preview = transfer.preview(backup, await transfer.readSnapshot());
      expect(preview.mergeChangesNothing, isTrue);
      expect(preview.keptOnDevice, 1);
      expect(preview.replaceChangesNothing, isFalse);
    });

    test('merging the same symptom under a new id adds no duplicate', () async {
      await db.symptomDao.add(
        SymptomLogsCompanion(
          id: const Value('mine'),
          date: Value(DateTime(2026, 3, 1)),
          symptomId: const Value('cramps'),
          severity: const Value(2),
        ),
      );
      final device = await transfer.readSnapshot();
      final backup = DataSnapshot(
        exportedAt: device.exportedAt,
        settings: device.settings,
        dayLogs: device.dayLogs,
        symptomLogs: [
          SymptomLog(
            id: 'theirs',
            date: DateTime(2026, 3, 1),
            symptomId: 'cramps',
            severity: 3,
            note: 'worse at night',
          ),
        ],
      );
      await transfer.apply(backup, RestoreMode.merge);
      final after = (await transfer.readSnapshot()).symptomLogs;
      expect(after.length, 1);
      expect(after.single.id, 'mine');
      expect(after.single.severity, 2);
      expect(after.single.note, 'worse at night');
    });

    test('an id reused for another day keeps both symptoms on merge', () async {
      await db.symptomDao.add(
        SymptomLogsCompanion(
          id: const Value('same'),
          date: Value(DateTime(2026, 3, 1)),
          symptomId: const Value('cramps'),
          severity: const Value(2),
        ),
      );
      final device = await transfer.readSnapshot();
      final backup = DataSnapshot(
        exportedAt: device.exportedAt,
        settings: device.settings,
        dayLogs: device.dayLogs,
        symptomLogs: [
          SymptomLog(
            id: 'same',
            date: DateTime(2026, 3, 9),
            symptomId: 'headache',
            severity: 1,
          ),
        ],
      );
      await transfer.apply(backup, RestoreMode.merge);
      final after = (await transfer.readSnapshot()).symptomLogs;
      expect(after.length, 2);
    });

    test('replace restores one symptom per day and kind', () async {
      final device = await transfer.readSnapshot();
      final backup = DataSnapshot(
        exportedAt: device.exportedAt,
        settings: device.settings,
        dayLogs: device.dayLogs,
        symptomLogs: [
          for (final id in ['a', 'b'])
            SymptomLog(
              id: id,
              date: DateTime(2026, 3, 1),
              symptomId: 'cramps',
              severity: 2,
            ),
        ],
      );
      await transfer.apply(backup, RestoreMode.replace);
      expect((await transfer.readSnapshot()).symptomLogs.length, 1);
    });

    test('undo puts back duplicate symptom rows exactly', () async {
      final device = await transfer.readSnapshot();
      final original = DataSnapshot(
        exportedAt: device.exportedAt,
        settings: device.settings,
        dayLogs: device.dayLogs,
        symptomLogs: [
          for (final e in [('a', 1, 'first'), ('b', 3, 'second')])
            SymptomLog(
              id: e.$1,
              date: DateTime(2026, 3, 1),
              symptomId: 'cramps',
              severity: e.$2,
              note: e.$3,
            ),
        ],
      );
      await transfer.apply(original, RestoreMode.replace, exactSettings: true);
      final after = (await transfer.readSnapshot()).symptomLogs;
      expect(after.map((s) => s.note).toSet(), {'first', 'second'});
    });

    test('symptom-only differences are not called identical', () async {
      final device = await transfer.readSnapshot();
      final backup = DataSnapshot(
        exportedAt: device.exportedAt,
        settings: device.settings,
        dayLogs: device.dayLogs,
        symptomLogs: [
          SymptomLog(
            id: 's-new',
            date: DateTime(2026, 3, 1),
            symptomId: 'headache',
            severity: 2,
          ),
        ],
      );
      final preview = transfer.preview(backup, device);
      expect(preview.newSymptoms, 1);
      expect(preview.mergeChangesNothing, isFalse);
    });

    test('a symptom changed under the same id is counted, and a missing '
        'note never equals the text "null"', () async {
      final device = await transfer.readSnapshot();
      SymptomLog symptom(String? note) => SymptomLog(
        id: 's1',
        date: DateTime(2026, 3, 1),
        symptomId: 'headache',
        severity: 2,
        note: note,
      );
      DataSnapshot withSymptom(String? note) => DataSnapshot(
        exportedAt: device.exportedAt,
        settings: device.settings,
        dayLogs: device.dayLogs,
        symptomLogs: [symptom(note)],
      );
      final preview = transfer.preview(withSymptom('null'), withSymptom(null));
      expect(preview.changedSymptoms, 1);
      expect(preview.replaceChangesNothing, isFalse);
    });

    test('settings-only differences are not called identical', () async {
      final device = await transfer.readSnapshot();
      final backup = DataSnapshot(
        exportedAt: device.exportedAt,
        settings: const AppSettings(
          onboardingCompleted: true,
          notificationPrivacyMode: NotificationPrivacyMode.private,
        ),
        dayLogs: device.dayLogs,
        symptomLogs: device.symptomLogs,
      );
      final preview = transfer.preview(backup, device);
      expect(preview.mergeChangesNothing, isTrue); // merge keeps device's
      expect(preview.mergeKeepsDevicePrivacy, isTrue);
      expect(preview.mergeTakesPrivacy, isFalse);
      expect(preview.replaceChangesNothing, isFalse);
    });
  });

  group('bad backups change nothing', () {
    test('wrong password', () async {
      final file = await backups.exportEncrypted('a long passphrase');
      expect(
        backups.openBackup(file, 'a long passphrase!'),
        throwsA(
          isA<BackupException>().having(
            (e) => e.kind,
            'kind',
            BackupErrorKind.wrongPasswordOrDamaged,
          ),
        ),
      );
    });

    test('corrupted file', () async {
      final file = await backups.exportEncrypted('a long passphrase');
      file[file.length ~/ 2] ^= 0xFF;
      expect(
        backups.openBackup(file, 'a long passphrase'),
        throwsA(
          isA<BackupException>().having(
            (e) => e.kind,
            'kind',
            BackupErrorKind.wrongPasswordOrDamaged,
          ),
        ),
      );
    });

    test('passwords shorter than 8 characters are refused', () {
      expect(backups.exportEncrypted('short'), throwsArgumentError);
    });

    test(
      'a valid backup with invalid contents is rejected before restore',
      () async {
        final bad = utf8.encode(
          jsonEncode({
            'format': 'flowsafe-data',
            'version': 1,
            'exportedAt': '2026-01-01T00:00:00Z',
            'settings': {
              'notificationPrivacyMode': 'private',
              'onboardingCompleted': true,
            },
            'dayLogs': [
              {
                'id': 'x',
                'date': '2026-02-30',
                'flow': 'heavy',
                'pain': null,
                'note': null,
                'createdAt': '2026-01-01T00:00:00Z',
                'updatedAt': '2026-01-01T00:00:00Z',
              },
            ],
            'symptomLogs': [],
          }),
        );
        final file = await fastCodec.encryptWithPassword(
          bad,
          'a long passphrase',
        );
        expect(
          backups.openBackup(file, 'a long passphrase'),
          throwsA(
            isA<BackupException>().having(
              (e) => e.kind,
              'kind',
              BackupErrorKind.invalidContent,
            ),
          ),
        );
      },
    );
  });

  group('JSON validation', () {
    Map<String, Object?> valid() => {
      'format': 'flowsafe-data',
      'version': 1,
      'exportedAt': '2026-01-01T00:00:00Z',
      'settings': {
        'notificationPrivacyMode': 'private',
        'onboardingCompleted': true,
      },
      'dayLogs': [
        {
          'id': 'x',
          'date': '2026-02-03',
          'flow': 'heavy',
          'pain': 4,
          'note': null,
          'createdAt': '2026-01-01T00:00:00Z',
          'updatedAt': '2026-01-01T00:00:00Z',
        },
      ],
      'symptomLogs': [],
    };

    void expectInvalid(
      void Function(Map<String, dynamic> j) mutate,
      BackupErrorKind kind,
    ) {
      final j = jsonDecode(jsonEncode(valid())) as Map<String, dynamic>;
      mutate(j);
      expect(
        () => DataSnapshot.fromJsonBytes(utf8.encode(jsonEncode(j))),
        throwsA(isA<BackupException>().having((e) => e.kind, 'kind', kind)),
      );
    }

    Map<String, dynamic> first(Map<String, dynamic> j) =>
        (j['dayLogs'] as List).first as Map<String, dynamic>;

    test('accepts a valid payload and round-trips the export', () async {
      expect(
        DataSnapshot.fromJsonBytes(utf8.encode(jsonEncode(valid()))).dayLogs,
        hasLength(1),
      );
      final snap = await transfer.readSnapshot();
      final again = DataSnapshot.fromJsonBytes(snap.toJsonBytes());
      expect(again.toJson()['dayLogs'], snap.toJson()['dayLogs']);
    });

    test('rejects each kind of bad field', () {
      expectInvalid(
        (j) => j['format'] = 'other',
        BackupErrorKind.invalidContent,
      );
      expectInvalid((j) => j['version'] = 2, BackupErrorKind.newerVersion);
      expectInvalid(
        (j) => first(j)['date'] = '2026-13-01',
        BackupErrorKind.invalidContent,
      );
      expectInvalid(
        (j) => first(j)['flow'] = 'gushing',
        BackupErrorKind.invalidContent,
      );
      expectInvalid(
        (j) => first(j)['pain'] = 11,
        BackupErrorKind.invalidContent,
      );
      expectInvalid(
        (j) => first(j)['note'] = 'x' * 10001,
        BackupErrorKind.invalidContent,
      );
      expectInvalid(
        (j) => first(j)['updatedAt'] = 'yesterday',
        BackupErrorKind.invalidContent,
      );
      expectInvalid(
        (j) => (j['dayLogs'] as List).add(first(j)),
        BackupErrorKind.invalidContent,
      );
      expectInvalid(
        (j) => j['settings'] = null,
        BackupErrorKind.invalidContent,
      );
    });

    test('rejects text that is not JSON', () {
      expect(
        () => DataSnapshot.fromJsonBytes(utf8.encode('date,flow')),
        throwsA(isA<BackupException>()),
      );
    });
  });

  group('CSV export', () {
    test('quotes, escapes and neutralises spreadsheet formulas', () async {
      await logs.upsert(day(6, note: '=HYPERLINK("http://x","click")'));
      await logs.upsert(day(7, note: '+1, -2 @ home'));
      final text = utf8.decode((await backups.exportCsv()).sublist(3));
      final lines = text.split('\r\n');
      expect(lines.first, 'date,flow,pain,note,updated_at');
      expect(
        lines[1],
        startsWith('2026-03-01,heavy,6,"cramps, ""bad"" day\nsecond'),
      );
      expect(
        text,
        contains(",\"'=HYPERLINK(\"\"http://x\"\",\"\"click\"\")\","),
      );
      expect(text, contains(",\"'+1, -2 @ home\","));
      expect(lines[4], startsWith('2026-03-04,,,note only 🌸,'));
    });

    test('starts with a UTF-8 byte-order mark for spreadsheet apps', () async {
      expect((await backups.exportCsv()).sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      expect(CsvExport.header, isNotEmpty);
    });
  });

  DataSnapshot emptySnapshot() => DataSnapshot(
    exportedAt: DateTime(2026),
    settings: const AppSettings(
      onboardingCompleted: true,
      notificationPrivacyMode: NotificationPrivacyMode.helpful,
    ),
    dayLogs: const [],
    symptomLogs: const [],
  );

  group('undo window', () {
    late DateTime now;
    late BackupService timed;

    setUp(() {
      now = DateTime.now();
      timed = BackupService(
        transfer: transfer,
        keyStore: InMemoryDeviceKeyStore.withKey(),
        dataDirectory: () async => dataDir,
        codec: fastCodec,
        clock: () => now,
      );
    });

    /// The current `undo-<id>` copy, or a path that doesn't exist.
    File undoFile() {
      final dir = Directory(p.join(dataDir.path, 'recovery'));
      final found = dir.existsSync()
          ? dir.listSync().whereType<File>().where(
              (f) => p.basename(f.path).startsWith('undo-'),
            )
          : const <File>[];
      return found.isEmpty ? File(p.join(dir.path, 'undo-none')) : found.first;
    }

    test('undo is offered for 24 hours, then destroyed', () async {
      await timed.restore(emptySnapshot(), RestoreMode.replace);
      final expires = await timed.undoExpiresAt();
      expect(expires, isNotNull);
      expect(
        expires!.difference(undoFile().lastModifiedSync()),
        BackupService.undoWindow,
      );

      now = now.add(const Duration(hours: 25));
      expect(await timed.hasUndo(), isFalse);
      expect(undoFile().existsSync(), isFalse);
      await expectLater(
        timed.undoLastRestore(),
        throwsA(
          isA<BackupException>().having(
            (e) => e.kind,
            'kind',
            BackupErrorKind.undoExpired,
          ),
        ),
      );
      expect(await db.cycleDayLogs.count().getSingle(), 0);
    });

    test('a failed restore keeps the earlier undo copy', () async {
      final original = await dayRows();
      await timed.restore(emptySnapshot(), RestoreMode.replace);
      final failing = BackupService(
        transfer: _FailingTransfer(db),
        keyStore: InMemoryDeviceKeyStore.withKey(),
        dataDirectory: () async => dataDir,
        codec: fastCodec,
      );
      await expectLater(
        failing.restore(emptySnapshot(), RestoreMode.merge),
        throwsA(isA<StateError>()),
      );
      // The first restore can still be undone with the real key.
      await timed.undoLastRestore();
      expect(await dayRows(), original);
    });

    test('launch cleanup removes expired copies and crash leftovers', () async {
      await timed.restore(emptySnapshot(), RestoreMode.replace);
      final leftover = File('${undoFile().path}.tmp')..writeAsStringSync('x');
      await BackupService.purgeStaleRecoveryFiles(dataDir, now: now);
      expect(leftover.existsSync(), isFalse);
      expect(undoFile().existsSync(), isTrue);

      // Measured from the file's own time, not a clock read before it was
      // written.
      final copy = undoFile();
      await BackupService.purgeStaleRecoveryFiles(
        dataDir,
        now: copy.lastModifiedSync().add(BackupService.undoWindow),
      );
      expect(copy.existsSync(), isFalse);
    });

    File pendingFile(String id) =>
        File(p.join(dataDir.path, 'recovery', 'pending-$id.fsrecovery'));

    test('crash before the restore committed: pending copy destroyed, '
        'earlier undo kept', () async {
      final original = await dayRows();
      await timed.restore(emptySnapshot(), RestoreMode.replace);
      final orphan = pendingFile('deadbeef' * 4)..writeAsStringSync('x');
      expect(await timed.hasUndo(), isTrue);
      expect(orphan.existsSync(), isFalse);
      await timed.undoLastRestore();
      expect(await dayRows(), original);
    });

    test(
      'crash after commit, before the copy was moved: still undoable',
      () async {
        final original = await dayRows();
        await timed.restore(emptySnapshot(), RestoreMode.replace);
        final id = (await transfer.committedRestoreId())!;
        undoFile().renameSync(pendingFile(id).path);
        expect(await timed.hasUndo(), isTrue);
        expect(pendingFile(id).existsSync(), isFalse);
        await timed.undoLastRestore();
        expect(await dayRows(), original);
      },
    );

    test(
      'launch cleanup leaves pending copies for the database to settle',
      () async {
        Directory(p.join(dataDir.path, 'recovery')).createSync();
        final pending = pendingFile('abc0' * 8)..writeAsStringSync('x');
        await BackupService.purgeStaleRecoveryFiles(
          dataDir,
          now: DateTime.now(),
        );
        expect(pending.existsSync(), isTrue);
      },
    );

    test('undo puts back an unfinished onboarding exactly', () async {
      await DriftSettingsRepository(db).update(
        const AppSettings(
          onboardingCompleted: false,
          notificationPrivacyMode: NotificationPrivacyMode.helpful,
        ),
      );
      await timed.restore(emptySnapshot(), RestoreMode.replace);
      expect(
        (await DriftSettingsRepository(db).read()).onboardingCompleted,
        isTrue,
      );
      await timed.undoLastRestore();
      expect(
        (await DriftSettingsRepository(db).read()).onboardingCompleted,
        isFalse,
      );
    });

    test(
      'a copy dated in the future (clock moved back) is not trusted',
      () async {
        await timed.restore(emptySnapshot(), RestoreMode.replace);
        undoFile().setLastModifiedSync(now.add(const Duration(days: 3)));
        expect(await timed.hasUndo(), isFalse);
        expect(undoFile().existsSync(), isFalse);
      },
    );

    test('expires exactly at 24 hours', () async {
      await timed.restore(emptySnapshot(), RestoreMode.replace);
      final written = undoFile().lastModifiedSync();
      now = written.add(BackupService.undoWindow - const Duration(seconds: 1));
      expect(await timed.hasUndo(), isTrue);
      now = written.add(BackupService.undoWindow);
      expect(await timed.hasUndo(), isFalse);
    });

    test(
      'restore refuses a stored key that differs from the open one',
      () async {
        DatabaseEncryption.rememberOpenKey('00' * 32);
        addTearDown(DatabaseEncryption.forgetOpenKey);
        final before = await dayRows();
        await expectLater(
          timed.restore(emptySnapshot(), RestoreMode.replace),
          throwsA(
            isA<BackupException>().having(
              (e) => e.kind,
              'kind',
              BackupErrorKind.deviceKeyUnavailable,
            ),
          ),
        );
        expect(await dayRows(), before);
      },
    );

    test('an older copy can never stand in for a newer restore', () async {
      // Restore A, then restore B, which commits but dies before its copy is
      // promoted; the clock is then moved back.
      await timed.restore(emptySnapshot(), RestoreMode.replace);
      final copyA = undoFile();
      final bytesA = copyA.readAsBytesSync();
      final nameA = copyA.path;
      await logs.upsert(
        CycleDayLog(
          id: 'between',
          date: DateTime(2026, 4, 1),
          flowLevel: FlowLevel.light,
          createdAt: DateTime(2026, 4, 1),
          updatedAt: DateTime(2026, 4, 1),
        ),
      );
      await timed.restore(await transfer.readSnapshot(), RestoreMode.replace);
      final idB = (await transfer.committedRestoreId())!;
      undoFile().renameSync(pendingFile(idB).path);
      File(nameA).writeAsBytesSync(bytesA);
      pendingFile(idB).setLastModifiedSync(now.add(const Duration(hours: 2)));

      await BackupService.purgeStaleRecoveryFiles(dataDir, now: now);
      expect(await timed.hasUndo(), isFalse);
      expect(File(nameA).existsSync(), isFalse);
      await expectLater(timed.undoLastRestore(), throwsA(anything));
      expect((await dayRows()).length, 1);
    });

    test('a copy left after an undo committed is never used again', () async {
      await timed.restore(emptySnapshot(), RestoreMode.replace);
      final copy = undoFile();
      final path = copy.path;
      final bytes = copy.readAsBytesSync();
      await timed.undoLastRestore();
      final afterUndo = await dayRows();
      // The app died before the copy was removed.
      File(path).writeAsBytesSync(bytes);
      expect(await timed.hasUndo(), isFalse);
      expect(File(path).existsSync(), isFalse);
      expect(await dayRows(), afterUndo);
    });

    test('overlapping recovery checks keep the committed copy', () async {
      await timed.restore(emptySnapshot(), RestoreMode.replace);
      final id = (await transfer.committedRestoreId())!;
      undoFile().renameSync(pendingFile(id).path);
      final results = await Future.wait([
        timed.hasUndo(),
        timed.hasUndo(),
        timed.undoExpiresAt().then((e) => e != null),
      ]);
      expect(results, [true, true, true]);
      expect(undoFile().existsSync(), isTrue);
    });

    test('a copy whose deletion failed is never offered again', () async {
      await timed.restore(emptySnapshot(), RestoreMode.replace);
      final copy = undoFile();
      now = copy.lastModifiedSync().add(const Duration(hours: 25));
      // Simulate a delete that failed after the rename: the leftover gets a
      // fresh modification time, as an overwrite would give it.
      final leftover = File('${copy.path}.discard');
      expect(await timed.hasUndo(), isFalse);
      expect(copy.existsSync(), isFalse);
      leftover.writeAsBytesSync([0, 0, 0]);
      now = DateTime.now();
      expect(await timed.hasUndo(), isFalse);
      await BackupService.purgeStaleRecoveryFiles(dataDir, now: now);
      expect(leftover.existsSync(), isFalse);
    });

    test('discarding deletes the undo copy', () async {
      await timed.restore(emptySnapshot(), RestoreMode.replace);
      await timed.discardUndo();
      expect(undoFile().existsSync(), isFalse);
      expect(await timed.hasUndo(), isFalse);
    });
  });

  group('restore never creates a device key', () {
    test('with no key, restore changes nothing and creates none', () async {
      final keyStore = InMemoryDeviceKeyStore();
      final svc = BackupService(
        transfer: transfer,
        keyStore: keyStore,
        dataDirectory: () async => dataDir,
        codec: fastCodec,
      );
      final before = await dayRows();
      await expectLater(
        svc.restore(await transfer.readSnapshot(), RestoreMode.replace),
        throwsA(
          isA<BackupException>().having(
            (e) => e.kind,
            'kind',
            BackupErrorKind.deviceKeyUnavailable,
          ),
        ),
      );
      expect(await keyStore.readDatabaseKey(), isNull);
      expect(await dayRows(), before);
      expect(await svc.hasUndo(), isFalse);
    });

    test('a key-store error stops the restore before any change', () async {
      final svc = BackupService(
        transfer: transfer,
        keyStore: _BrokenKeyStore(),
        dataDirectory: () async => dataDir,
        codec: fastCodec,
      );
      final before = await dayRows();
      await expectLater(
        svc.restore(await transfer.readSnapshot(), RestoreMode.replace),
        throwsA(isA<BackupException>()),
      );
      expect(await dayRows(), before);
    });
  });

  test('exports never contain the device key', () async {
    final keyStore = InMemoryDeviceKeyStore.withKey();
    final svc = BackupService(
      transfer: transfer,
      keyStore: keyStore,
      dataDirectory: () async => dataDir,
      codec: fastCodec,
    );
    await svc.restore(await transfer.readSnapshot(), RestoreMode.merge);
    final key = (await keyStore.readDatabaseKey())!;
    final json = utf8.decode(await svc.exportJson());
    expect(json.contains(base64Encode(key)), isFalse);
    final decrypted = await fastCodec.decryptWithPassword(
      await svc.exportEncrypted('a long passphrase'),
      'a long passphrase',
    );
    expect(utf8.decode(decrypted).contains(base64Encode(key)), isFalse);
    expect(await db.cycleDayLogs.count().getSingle(), 5);
  });
}

class _BrokenKeyStore implements DeviceKeyStore {
  @override
  Future<Uint8List?> readDatabaseKey() =>
      throw const KeyStoreException('read failed');

  @override
  Future<Uint8List> createDatabaseKey() =>
      throw StateError('restore must never create a key');

  @override
  Future<void> deleteDatabaseKey() async {}
}

class _FailingTransfer extends DataTransferService {
  _FailingTransfer(super.db);

  @override
  Future<RestoreResult> apply(
    DataSnapshot incoming,
    RestoreMode mode, {
    String? restoreId,
    bool exactSettings = false,
  }) => throw StateError('simulated failure');
}
