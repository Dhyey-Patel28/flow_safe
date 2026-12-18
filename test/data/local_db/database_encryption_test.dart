import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/local_db/database_encryption.dart';
import 'package:flow_safe/data/models/app_settings.dart';
import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/repositories/cycle_log_repository.dart';
import 'package:flow_safe/data/repositories/settings_repository.dart';
import 'package:flow_safe/services/backup/data_transfer_service.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Uses the real SQLite3MultipleCiphers library (selected via the sqlite3
/// build hook) on real files.
void main() {
  late Directory dir;
  late File main;
  late InMemoryDeviceKeyStore keys;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('flowsafe_enc');
    main = File(p.join(dir.path, 'flow_safe.sqlite'));
    keys = InMemoryDeviceKeyStore();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> writePlaintextDatabase() async {
    final db = AppDatabase.forTesting(NativeDatabase(main));
    final repo = DriftCycleLogRepository(db);
    for (var d = 1; d <= 5; d++) {
      await repo.upsert(
        CycleDayLog(
          id: 'r$d',
          date: DateTime(2026, 5, d),
          flowLevel: FlowLevel.values[d],
          painLevel: d,
          note: 'private note $d',
          createdAt: DateTime(2026, 5, d, 7),
          updatedAt: DateTime(2026, 5, d, 7),
        ),
      );
    }
    await DriftSettingsRepository(db).update(
      const AppSettings(
        onboardingCompleted: true,
        notificationPrivacyMode: NotificationPrivacyMode.helpful,
      ),
    );
    await db.close();
  }

  AppDatabase openEncrypted(String hexKey) => AppDatabase.forTesting(
    NativeDatabase(
      main,
      setup: (db) => DatabaseEncryption.applyKey(db, hexKey),
    ),
  );

  Future<Object?> readAll(String hexKey) async {
    final db = openEncrypted(hexKey);
    try {
      final snap = await DataTransferService(db).readSnapshot();
      return jsonEncode({
        'days': snap.toJson()['dayLogs'],
        'settings': snap.toJson()['settings'],
      });
    } finally {
      await db.close();
    }
  }

  Future<Object?> readPlain() async {
    final db = AppDatabase.forTesting(NativeDatabase(main));
    try {
      final snap = await DataTransferService(db).readSnapshot();
      return jsonEncode({
        'days': snap.toJson()['dayLogs'],
        'settings': snap.toJson()['settings'],
      });
    } finally {
      await db.close();
    }
  }

  bool rawContains(String text) =>
      latin1.decode(main.readAsBytesSync()).contains(text);

  test('a new install creates a key and an encrypted database', () async {
    final hexKey = await DatabaseEncryption.prepare(main, keys);
    expect(await keys.readDatabaseKey(), isNotNull);
    final db = openEncrypted(hexKey);
    await DriftCycleLogRepository(db).upsert(
      CycleDayLog(
        id: 'x',
        date: DateTime(2026),
        flowLevel: FlowLevel.heavy,
        note: 'secret words',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
    await db.close();
    expect(await DatabaseEncryption.isPlaintextSqlite(main), isFalse);
    expect(rawContains('secret words'), isFalse);
    expect(rawContains('cycle_day_logs'), isFalse); // even the schema is hidden
  });

  test(
    'an existing unencrypted database is converted with every record intact',
    () async {
      await writePlaintextDatabase();
      final before = await readPlain();
      expect(rawContains('private note 3'), isTrue);

      final hexKey = await DatabaseEncryption.prepare(main, keys);

      expect(await DatabaseEncryption.isPlaintextSqlite(main), isFalse);
      expect(rawContains('private note'), isFalse);
      expect(await readAll(hexKey), before);
      expect(
        File(DatabaseEncryption.plaintextOldPath(main)).existsSync(),
        isFalse,
      );
      expect(
        File(DatabaseEncryption.encryptingPath(main)).existsSync(),
        isFalse,
      );
      expect(dir.listSync().map((e) => p.basename(e.path)), [
        'flow_safe.sqlite',
      ]);
    },
  );

  test('reopening after an app restart works and needs the same key', () async {
    await writePlaintextDatabase();
    final before = await readPlain();
    final hexKey = await DatabaseEncryption.prepare(main, keys);
    // "Restart": prepare again with the same key store.
    final again = await DatabaseEncryption.prepare(main, keys);
    expect(again, hexKey);
    expect(await readAll(again), before);
  });

  test('without its key the database is refused and left untouched', () async {
    await writePlaintextDatabase();
    await DatabaseEncryption.prepare(main, keys);
    final bytes = main.readAsBytesSync();
    await expectLater(
      DatabaseEncryption.prepare(main, InMemoryDeviceKeyStore()),
      throwsA(isA<DatabaseKeyMissingException>()),
    );
    expect(main.readAsBytesSync(), bytes);
  });

  test(
    'a different key is rejected; nothing falls back to plaintext',
    () async {
      await writePlaintextDatabase();
      await DatabaseEncryption.prepare(main, keys);
      final other = InMemoryDeviceKeyStore();
      await other.createDatabaseKey();
      await expectLater(
        DatabaseEncryption.prepare(main, other),
        throwsA(isA<DatabaseKeyRejectedException>()),
      );
      final db = openEncrypted('00' * 32);
      await expectLater(db.customSelect('SELECT 1').get(), throwsA(anything));
      await db.close().catchError((_) {});
    },
  );

  test(
    'a damaged unencrypted database is not converted and not changed',
    () async {
      await writePlaintextDatabase();
      final bytes = main.readAsBytesSync();
      // Corrupt the header of every page after the first (keeping the file
      // header), so SQLite's integrity check genuinely fails.
      for (var page = 4096; page < bytes.length; page += 4096) {
        for (var i = page; i < page + 12; i++) {
          bytes[i] = 0xAA;
        }
      }
      main.writeAsBytesSync(bytes);
      await expectLater(
        DatabaseEncryption.prepare(main, keys),
        throwsA(isA<DatabaseMigrationException>()),
      );
      expect(main.readAsBytesSync(), bytes);
      expect(
        File(DatabaseEncryption.encryptingPath(main)).existsSync(),
        isFalse,
      );
    },
  );

  group('recovers from a crash at every step of the conversion', () {
    test(
      'crash while building the encrypted copy: copy discarded, redone',
      () async {
        await writePlaintextDatabase();
        final before = await readPlain();
        File(
          DatabaseEncryption.encryptingPath(main),
        ).writeAsBytesSync([1, 2, 3]);
        final hexKey = await DatabaseEncryption.prepare(main, keys);
        expect(await readAll(hexKey), before);
        expect(
          File(DatabaseEncryption.encryptingPath(main)).existsSync(),
          isFalse,
        );
      },
    );

    test(
      'crash between the two renames: verified copy moved into place',
      () async {
        await writePlaintextDatabase();
        final before = await readPlain();
        // Produce a verified encrypted copy the way the migration does, then
        // stop right after the first rename.
        final key = await keys.createDatabaseKey();
        final hexKey = key
            .map((b) => b.toRadixString(16).padLeft(2, '0'))
            .join();
        final scratch = File(p.join(dir.path, 'scratch.sqlite'));
        main.copySync(scratch.path);
        await DatabaseEncryption.migratePlaintext(scratch, hexKey);
        scratch.renameSync(DatabaseEncryption.encryptingPath(main));
        main.renameSync(DatabaseEncryption.plaintextOldPath(main));
        expect(main.existsSync(), isFalse);

        expect(await DatabaseEncryption.prepare(main, keys), hexKey);
        expect(await readAll(hexKey), before);
        expect(
          File(DatabaseEncryption.plaintextOldPath(main)).existsSync(),
          isFalse,
        );
      },
    );

    test(
      'crash after the swap, before cleanup: plaintext copy removed',
      () async {
        await writePlaintextDatabase();
        final before = await readPlain();
        final leftover = File(DatabaseEncryption.plaintextOldPath(main));
        main.copySync('${leftover.path}.keep');
        final hexKey = await DatabaseEncryption.prepare(main, keys);
        // Put the plaintext original back beside the encrypted database, as if
        // the app died just before deleting it.
        File('${leftover.path}.keep').renameSync(leftover.path);
        expect(leftover.existsSync(), isTrue);

        await DatabaseEncryption.prepare(main, keys);
        expect(leftover.existsSync(), isFalse);
        expect(await readAll(hexKey), before);
      },
    );

    test(
      'original renamed but no copy: rolled back and converted again',
      () async {
        await writePlaintextDatabase();
        final before = await readPlain();
        main.renameSync(DatabaseEncryption.plaintextOldPath(main));
        final hexKey = await DatabaseEncryption.prepare(main, keys);
        expect(await readAll(hexKey), before);
        expect(
          File(DatabaseEncryption.plaintextOldPath(main)).existsSync(),
          isFalse,
        );
      },
    );

    test(
      'plaintext copy is kept if the encrypted database cannot be proven',
      () async {
        await writePlaintextDatabase();
        main.copySync(DatabaseEncryption.plaintextOldPath(main));
        main.writeAsBytesSync(
          List<int>.filled(8192, 7),
        ); // garbage "encrypted" file
        await keys.createDatabaseKey();
        await expectLater(
          DatabaseEncryption.prepare(main, keys),
          throwsA(isA<DatabaseMigrationException>()),
        );
        expect(
          File(DatabaseEncryption.plaintextOldPath(main)).existsSync(),
          isTrue,
        );
      },
    );

    test(
      'an original is not renamed away from its own write-ahead log',
      () async {
        final old = File(DatabaseEncryption.plaintextOldPath(main))
          ..writeAsBytesSync([1, 2, 3]);
        final wal = File('${old.path}-wal')..writeAsBytesSync([9, 9]);
        await expectLater(
          DatabaseEncryption.prepare(main, keys),
          throwsA(
            isA<DatabaseMigrationException>().having(
              (e) => e.stage,
              'stage',
              'conversion-sidecars',
            ),
          ),
        );
        expect(old.readAsBytesSync(), [1, 2, 3]);
        expect(wal.readAsBytesSync(), [9, 9]);
        expect(main.existsSync(), isFalse);
      },
    );

    test('a verified copy is not promoted without its own journal', () async {
      final old = File(DatabaseEncryption.plaintextOldPath(main))
        ..writeAsBytesSync([1]);
      final copy = File(DatabaseEncryption.encryptingPath(main))
        ..writeAsBytesSync([2]);
      final journal = File('${copy.path}-journal')..writeAsBytesSync([3]);
      await expectLater(
        DatabaseEncryption.prepare(main, keys),
        throwsA(
          isA<DatabaseMigrationException>().having(
            (e) => e.stage,
            'stage',
            'conversion-sidecars',
          ),
        ),
      );
      expect(old.readAsBytesSync(), [1]);
      expect(copy.readAsBytesSync(), [2]);
      expect(journal.readAsBytesSync(), [3]);
      expect(main.existsSync(), isFalse);
    });

    test('a plaintext original with a log is never destroyed, even when a '
        'clean encrypted copy exists', () async {
      final old = File(DatabaseEncryption.plaintextOldPath(main))
        ..writeAsBytesSync([1]);
      final wal = File('${old.path}-wal')..writeAsBytesSync([7, 7]);
      final copy = File(DatabaseEncryption.encryptingPath(main))
        ..writeAsBytesSync([2]);
      await expectLater(
        DatabaseEncryption.prepare(main, keys),
        throwsA(isA<DatabaseMigrationException>()),
      );
      expect(old.readAsBytesSync(), [1]);
      expect(wal.readAsBytesSync(), [7, 7]);
      expect(copy.readAsBytesSync(), [2]);
      expect(main.existsSync(), isFalse);
    });

    test('a log left under the database name is not adopted by a promoted '
        'file', () async {
      final copy = File(DatabaseEncryption.encryptingPath(main))
        ..writeAsBytesSync([2]);
      final orphan = File('${main.path}-wal')..writeAsBytesSync([5]);
      final old = File(DatabaseEncryption.plaintextOldPath(main))
        ..writeAsBytesSync([1]);
      await expectLater(
        DatabaseEncryption.prepare(main, keys),
        throwsA(isA<DatabaseMigrationException>()),
      );
      expect(copy.existsSync(), isTrue);
      expect(old.existsSync(), isTrue);
      expect(orphan.readAsBytesSync(), [5]);
      expect(main.existsSync(), isFalse);
    });

    test('an encrypted copy found alone is never discarded', () async {
      // Its original or database is in another folder (a split move).
      File(DatabaseEncryption.encryptingPath(main)).writeAsBytesSync([1, 2]);
      await expectLater(
        DatabaseEncryption.prepare(main, keys),
        throwsA(isA<DatabaseMigrationException>()),
      );
      expect(File(DatabaseEncryption.encryptingPath(main)).readAsBytesSync(), [
        1,
        2,
      ]);
      expect(main.existsSync(), isFalse);
    });
  });

  test('zero-overwrite keeps the length and leaves only zeros', () async {
    final f = File(p.join(dir.path, 'z'))
      ..writeAsBytesSync(List<int>.generate(200000, (i) => i % 251 + 1));
    await DatabaseEncryption.overwriteWithZeros(f);
    final bytes = f.readAsBytesSync();
    expect(bytes.length, 200000);
    expect(bytes.every((b) => b == 0), isTrue);
  });

  test('the device key never appears in the database file', () async {
    await writePlaintextDatabase();
    await DatabaseEncryption.prepare(main, keys);
    final key = (await keys.readDatabaseKey())!;
    final raw = main.readAsBytesSync();
    final hexKey = key.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    expect(latin1.decode(raw).contains(hexKey), isFalse);
    expect(await keys.readDatabaseKey(), key);
  });

  group('temporary key-storage errors', () {
    test('are retried and then succeed', () async {
      final flaky = _FlakyKeyStore(failures: 2);
      final hexKey = await DatabaseEncryption.prepareWithRetry(
        main,
        flaky,
        delays: const [Duration.zero, Duration.zero, Duration.zero],
      );
      expect(hexKey, hasLength(64));
      expect(flaky.reads, greaterThanOrEqualTo(3));
    });

    test('give up after a few attempts with a clear error', () async {
      final broken = _FlakyKeyStore(failures: 100);
      await expectLater(
        DatabaseEncryption.prepareWithRetry(
          main,
          broken,
          delays: const [Duration.zero, Duration.zero],
        ),
        throwsA(isA<DatabaseKeyStoreException>()),
      );
      expect(broken.reads, 3);
    });

    test('definite problems are not retried', () async {
      await writePlaintextDatabase();
      await DatabaseEncryption.prepare(main, keys);
      final empty = _FlakyKeyStore(failures: 0);
      await expectLater(
        DatabaseEncryption.prepareWithRetry(
          main,
          empty,
          delays: const [Duration.zero, Duration.zero],
        ),
        throwsA(isA<DatabaseKeyMissingException>()),
      );
      expect(empty.reads, 1);
    });
  });
}

class _FlakyKeyStore implements DeviceKeyStore {
  _FlakyKeyStore({required this.failures});

  int failures;
  int reads = 0;
  final _inner = InMemoryDeviceKeyStore();

  @override
  Future<Uint8List?> readDatabaseKey() async {
    reads++;
    if (failures > 0) {
      failures--;
      throw const KeyStoreException('temporarily unavailable');
    }
    return _inner.readDatabaseKey();
  }

  @override
  Future<Uint8List> createDatabaseKey() => _inner.createDatabaseKey();

  @override
  Future<void> deleteDatabaseKey() => _inner.deleteDatabaseKey();
}
