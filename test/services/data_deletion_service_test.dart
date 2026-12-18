import 'dart:typed_data';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/local_db/database_encryption.dart';
import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/repositories/cycle_log_repository.dart';
import 'package:flow_safe/services/security/app_lock_service.dart';
import 'package:flow_safe/services/security/data_deletion_service.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  late File main;
  late InMemoryDeviceKeyStore keys;
  late DataDeletionService deletion;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('flowsafe_delete');
    main = File(p.join(dir.path, 'flow_safe.sqlite'));
    keys = InMemoryDeviceKeyStore();
    deletion = DataDeletionService(
      keyStore: keys,
      dataDirectory: () async => dir,
    );
  });
  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  Future<String> createEncryptedDataWithExtras() async {
    final hexKey = await DatabaseEncryption.prepare(main, keys);
    final db = AppDatabase.forTesting(
      NativeDatabase(
        main,
        setup: (d) => DatabaseEncryption.applyKey(d, hexKey),
      ),
    );
    await DriftCycleLogRepository(db).upsert(
      CycleDayLog(
        id: 'a',
        date: DateTime(2026, 6, 1),
        flowLevel: FlowLevel.heavy,
        note: 'to be deleted',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
    await db.close();
    Directory(p.join(dir.path, 'recovery')).createSync();
    File(
      p.join(dir.path, 'recovery', 'before-last-restore.fsrecovery'),
    ).writeAsBytesSync([1, 2, 3]);
    File('${main.path}.unreadable-1').writeAsBytesSync([4, 5, 6]);
    File('${main.path}-journal').writeAsBytesSync([7]);
    return hexKey;
  }

  test(
    'deletes every file and the key, leaving an empty private folder',
    () async {
      await createEncryptedDataWithExtras();
      await deletion.deleteEverything();
      expect(await keys.readDatabaseKey(), isNull);
      expect(dir.listSync(), isEmpty);
    },
  );

  test('the next start creates a new key and an empty database', () async {
    final oldKey = await createEncryptedDataWithExtras();
    final oldBytes = main.readAsBytesSync();
    await deletion.deleteEverything();

    final newKey = await DatabaseEncryption.prepare(main, keys);
    expect(newKey, isNot(oldKey));
    final db = AppDatabase.forTesting(
      NativeDatabase(
        main,
        setup: (d) => DatabaseEncryption.applyKey(d, newKey),
      ),
    );
    expect(await DriftCycleLogRepository(db).all(), isEmpty);
    await db.close();

    // Crypto-shredding: a copy of the old file is useless with the new key.
    final copy = File(p.join(dir.path, 'old-copy'))..writeAsBytesSync(oldBytes);
    final stale = AppDatabase.forTesting(
      NativeDatabase(
        copy,
        setup: (d) => DatabaseEncryption.applyKey(d, newKey),
      ),
    );
    await expectLater(stale.customSelect('SELECT 1').get(), throwsA(anything));
    await stale.close().catchError((_) {});
  });

  test('an interrupted deletion is finished on the next start', () async {
    await createEncryptedDataWithExtras();
    // Simulate a crash right after the marker was written.
    File(
      p.join(dir.path, DataDeletionService.markerName),
    ).writeAsStringSync('1');

    expect(await DataDeletionService.finishPendingDeletion(dir, keys), isTrue);
    expect(await keys.readDatabaseKey(), isNull);
    expect(dir.listSync(), isEmpty);
    expect(await DataDeletionService.finishPendingDeletion(dir, keys), isFalse);
  });

  test(
    'a crash after the key was destroyed still ends fully deleted',
    () async {
      await createEncryptedDataWithExtras();
      File(
        p.join(dir.path, DataDeletionService.markerName),
      ).writeAsStringSync('1');
      await keys.deleteDatabaseKey();
      expect(main.existsSync(), isTrue);

      await DataDeletionService.finishPendingDeletion(dir, keys);
      expect(dir.listSync(), isEmpty);
    },
  );

  group('copies in the pre-v3 location', () {
    late Directory legacy;

    setUp(() {
      legacy = Directory.systemTemp.createTempSync('flowsafe_legacy');
      for (final name in [
        'flow_safe.sqlite',
        'flow_safe.sqlite-wal',
        'flow_safe.sqlite.plaintext-old',
      ]) {
        File(p.join(legacy.path, name)).writeAsStringSync('old records');
      }
      File(p.join(legacy.path, 'unrelated.txt')).writeAsStringSync('keep');
      File(
        p.join(legacy.path, 'flow_safe.sqlite.personal-copy'),
      ).writeAsStringSync('keep');
      // A plain-text export copy left by the iOS save dialog.
      File(
        p.join(legacy.path, 'FlowSafe-2026-12-17.json'),
      ).writeAsStringSync('{"dayLogs": []}');
    });
    tearDown(() => legacy.deleteSync(recursive: true));

    List<String> legacyNames() =>
        legacy.listSync().map((e) => p.basename(e.path)).toList();

    test('are deleted so they cannot be moved back in', () async {
      await createEncryptedDataWithExtras();
      await DataDeletionService(
        keyStore: keys,
        dataDirectory: () async => dir,
        legacyDirectory: () async => legacy,
      ).deleteEverything();
      expect(dir.listSync(), isEmpty);
      expect(legacyNames()..sort(), [
        'flow_safe.sqlite.personal-copy',
        'unrelated.txt',
      ]);
    });

    test('are deleted when an interrupted deletion finishes', () async {
      await createEncryptedDataWithExtras();
      File(
        p.join(dir.path, DataDeletionService.markerName),
      ).writeAsStringSync('1');
      await DataDeletionService.finishPendingDeletion(
        dir,
        keys,
        legacyDirectory: () async => legacy,
      );
      expect(legacyNames()..sort(), [
        'flow_safe.sqlite.personal-copy',
        'unrelated.txt',
      ]);
    });
  });

  test('deleting everything also removes the app lock', () async {
    final lock = InMemoryAppLockStore();
    lock.record = AppLockRecord(
      salt: Uint8List(16),
      hash: Uint8List(32),
      memoryKiB: 1024,
      passes: 1,
    );
    await createEncryptedDataWithExtras();
    await DataDeletionService(
      keyStore: keys,
      dataDirectory: () async => dir,
      appLock: lock,
    ).deleteEverything();
    expect(lock.record, isNull);
  });

  test(
    'a lock that cannot be removed leaves the deletion to be finished',
    () async {
      final lock = InMemoryAppLockStore()..failing = true;
      await createEncryptedDataWithExtras();
      await expectLater(
        DataDeletionService(
          keyStore: keys,
          dataDirectory: () async => dir,
          appLock: lock,
        ).deleteEverything(),
        throwsA(isA<KeyStoreException>()),
      );
      expect(await keys.readDatabaseKey(), isNull);
      // Next launch: the lock works again and the pending deletion finishes.
      lock.failing = false;
      lock.record = AppLockRecord(
        salt: Uint8List(16),
        hash: Uint8List(32),
        memoryKiB: 1024,
        passes: 1,
      );
      expect(
        await DataDeletionService.finishPendingDeletion(
          dir,
          keys,
          appLock: lock,
        ),
        isTrue,
      );
      expect(lock.record, isNull);
    },
  );

  test('if the marker cannot be written, nothing is deleted', () async {
    await createEncryptedDataWithExtras();
    final broken = DataDeletionService(
      keyStore: keys,
      dataDirectory: () async => Directory(p.join(dir.path, 'missing', 'x')),
    );
    await expectLater(
      broken.deleteEverything(),
      throwsA(isA<DeletionNotStartedException>()),
    );
    expect(await keys.readDatabaseKey(), isNotNull);
    expect(main.existsSync(), isTrue);
  });

  test(
    'links in the data folder are removed without touching their target',
    () async {
      final outside = Directory.systemTemp.createTempSync('flowsafe_outside');
      addTearDown(() => outside.deleteSync(recursive: true));
      final target = File(p.join(outside.path, 'keep.txt'))
        ..writeAsStringSync('keep');
      Link(p.join(dir.path, 'link')).createSync(target.path);
      await deletion.deleteEverything();
      expect(target.readAsStringSync(), 'keep');
      expect(dir.listSync(), isEmpty);
    },
    // Creating links on Windows needs extra privileges.
    skip: Platform.isWindows,
  );

  test('no pending deletion leaves everything alone', () async {
    await createEncryptedDataWithExtras();
    final before = dir.listSync(recursive: true).length;
    expect(await DataDeletionService.finishPendingDeletion(dir, keys), isFalse);
    expect(dir.listSync(recursive: true).length, before);
    expect(await keys.readDatabaseKey(), isNotNull);
  });

  test('a half-written marker never deletes anything', () async {
    await createEncryptedDataWithExtras();
    File(
      p.join(dir.path, DataDeletionService.markerName),
    ).writeAsStringSync('');
    File(p.join(dir.path, '.delete-pending.tmp')).writeAsStringSync('flow');

    expect(await DataDeletionService.finishPendingDeletion(dir, keys), isFalse);
    expect(await keys.readDatabaseKey(), isNotNull);
    expect(main.existsSync(), isTrue);
    expect(
      File(p.join(dir.path, DataDeletionService.markerName)).existsSync(),
      isFalse,
    );
  });

  test(
    'an export copy that cannot be removed keeps deletion pending',
    () async {
      final legacy = Directory(
        p.join(dir.path, '..', '${p.basename(dir.path)}_docs'),
      )..createSync();
      addTearDown(() => legacy.deleteSync(recursive: true));
      File(
        p.join(legacy.path, 'FlowSafe-2026-12-02.json'),
      ).writeAsStringSync('{}');
      final withLegacy = DataDeletionService(
        keyStore: keys,
        dataDirectory: () async => dir,
        legacyDirectory: () async => legacy,
      );
      await createEncryptedDataWithExtras();
      // Make the plain-text copy impossible to delete: an open file on
      // Windows, a read-only folder elsewhere.
      final locked = File(
        p.join(legacy.path, 'FlowSafe-2026-12-02.json'),
      ).openSync(mode: FileMode.append);
      addTearDown(locked.closeSync);
      if (!Platform.isWindows) {
        await Process.run('chmod', ['555', legacy.path]);
        addTearDown(() => Process.runSync('chmod', ['755', legacy.path]));
      }
      await expectLater(withLegacy.deleteEverything(), throwsA(anything));
      expect(
        File(p.join(dir.path, DataDeletionService.markerName)).existsSync(),
        isTrue,
      );
    },
  );
}
