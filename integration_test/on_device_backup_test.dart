// Runs on a real Android/iOS device or emulator:
//   flutter test integration_test -d <device> --no-uninstall
// (--no-uninstall keeps the app and its data installed afterwards.)
//
// Proves on the device itself that the crypto produces the same results as
// the independent pyca/OpenSSL implementation, that SQLite3MultipleCiphers
// encrypts, that platform key storage works, and that a full backup and
// restore round-trips. Everything uses temporary files and a test-only key
// name, so the app's real data and key are never touched.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/repositories/cycle_log_repository.dart';
import 'package:flow_safe/services/backup/backup_codec.dart';
import 'package:flow_safe/services/backup/backup_service.dart';
import 'package:flow_safe/services/backup/data_transfer_service.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

import 'fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final vectors = jsonDecode(vectorsJson) as Map<String, dynamic>;
  List<int> hex(String s) => [
    for (var i = 0; i < s.length; i += 2)
      int.parse(s.substring(i, i + 2), radix: 16),
  ];
  late Directory tmp;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('flowsafe_device_test');
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  group('crypto matches pyca/OpenSSL on this device', () {
    for (final c
        in (vectors['argon2id'] as List).cast<Map<String, dynamic>>()) {
      testWidgets(
        'Argon2id m=${c['memoryKiB']} t=${c['passes']} p=${c['lanes']}',
        (_) async {
          final sw = Stopwatch()..start();
          final key = await BackupCodec.deriveArgon2idKey(
            utf8.encode(c['password'] as String),
            hex(c['salt'] as String),
            KdfParams(
              memoryKiB: c['memoryKiB'] as int,
              passes: c['passes'] as int,
              lanes: c['lanes'] as int,
            ),
          );
          // ignore: avoid_print
          print(
            'DEVICE TIMING argon2id m=${c['memoryKiB']} t=${c['passes']} p=${c['lanes']}: ${sw.elapsedMilliseconds} ms',
          );
          expect(key, hex(c['key'] as String));
        },
      );
    }

    testWidgets('AES-256-GCM vector', (_) async {
      final g = vectors['aes256gcm'] as Map<String, dynamic>;
      final box = await AesGcm.with256bits().encrypt(
        hex(g['plaintext'] as String),
        secretKey: SecretKey(hex(g['key'] as String)),
        nonce: hex(g['nonce'] as String),
        aad: hex(g['aad'] as String),
      );
      expect([
        ...box.cipherText,
        ...box.mac.bytes,
      ], hex(g['ciphertextAndTag'] as String));
    });

    testWidgets('opens the backup made by the Python tool', (_) async {
      final sw = Stopwatch()..start();
      final clear = await const BackupCodec().decryptWithPassword(
        base64Decode(pythonMadeBackupBase64),
        'correct horse battery staple',
      );
      // ignore: avoid_print
      print(
        'DEVICE TIMING open default-cost backup: ${sw.elapsedMilliseconds} ms',
      );
      expect(clear, base64Decode(pythonMadePayloadBase64));
    });
  });

  group('SQLite3MultipleCiphers on this device', () {
    testWidgets('encrypts, rekeys plaintext, rejects wrong key', (_) async {
      // ignore: avoid_print
      print('DEVICE sqlite: ${sql.sqlite3.version.libVersion}');
      final path = '${tmp.path}/mc.sqlite';
      var db = sql.sqlite3.open(path);
      expect(db.select('PRAGMA cipher').first.values.first, 'chacha20');
      db
        ..execute('CREATE TABLE t(x TEXT)')
        ..execute("INSERT INTO t VALUES ('secret note')")
        ..close();
      expect(
        ascii.decode(File(path).readAsBytesSync().sublist(0, 15)),
        'SQLite format 3',
      );

      db = sql.sqlite3.open(path)..execute("PRAGMA hexrekey = '${'ab' * 32}'");
      db.close();
      final raw = File(path).readAsBytesSync();
      expect(latin1.decode(raw.sublist(0, 15)) == 'SQLite format 3', isFalse);
      expect(latin1.decode(raw).contains('secret note'), isFalse);

      db = sql.sqlite3.open(path)..execute("PRAGMA hexkey = '${'cd' * 32}'");
      expect(() => db.select('SELECT * FROM t'), throwsA(anything));
      db.close();

      db = sql.sqlite3.open(path)..execute("PRAGMA hexkey = '${'ab' * 32}'");
      expect(db.select('SELECT x FROM t').single['x'], 'secret note');
      expect(db.select('PRAGMA integrity_check').single.values.first, 'ok');
      db.close();
    });
  });

  group('platform key storage', () {
    testWidgets('create, read back, refuse overwrite, delete', (_) async {
      final store = SecureDeviceKeyStore(
        keyName: 'flowsafe.on_device_test_key',
      );
      await store.deleteDatabaseKey();
      expect(await store.readDatabaseKey(), isNull);
      final key = await store.createDatabaseKey();
      expect(key, hasLength(32));
      expect(await store.readDatabaseKey(), key);
      await expectLater(
        store.createDatabaseKey(),
        throwsA(isA<KeyStoreException>()),
      );
      await store.deleteDatabaseKey();
      expect(await store.readDatabaseKey(), isNull);
    });
  });

  group('backup and restore journey on this device', () {
    testWidgets('default-cost backup, change data, restore, reopen', (_) async {
      final path = '${tmp.path}/journey.sqlite';
      var db = AppDatabase.forTesting(NativeDatabase(File(path)));
      final repo = DriftCycleLogRepository(db);
      for (var d = 1; d <= 5; d++) {
        await repo.upsert(
          CycleDayLog(
            id: 'device-$d',
            date: DateTime(2026, 4, d),
            flowLevel: FlowLevel.values[d],
            painLevel: d,
            note: 'disposable record $d',
            createdAt: DateTime(2026, 4, d, 9),
            updatedAt: DateTime(2026, 4, d, 9),
          ),
        );
      }
      final backups = BackupService(
        transfer: DataTransferService(db),
        keyStore: InMemoryDeviceKeyStore.withKey(),
        dataDirectory: () async => tmp,
      );
      final before = (await DataTransferService(
        db,
      ).readSnapshot()).toJson()['dayLogs'];

      final sw = Stopwatch()..start();
      final file = await backups.exportEncrypted('device test passphrase');
      // ignore: avoid_print
      print(
        'DEVICE TIMING create default-cost backup: ${sw.elapsedMilliseconds} ms',
      );

      await repo.deleteForDate(DateTime(2026, 4, 2));
      await db.customStatement("UPDATE cycle_day_logs SET note = 'changed'");

      await expectLater(
        backups.openBackup(file, 'wrong passphrase'),
        throwsA(isA<BackupException>()),
      );
      final corrupted = Uint8List.fromList(file)..[file.length - 5] ^= 1;
      await expectLater(
        backups.openBackup(corrupted, 'device test passphrase'),
        throwsA(isA<BackupException>()),
      );

      final incoming = await backups.openBackup(file, 'device test passphrase');
      await backups.restore(incoming, RestoreMode.replace);
      await db.close();

      db = AppDatabase.forTesting(NativeDatabase(File(path)));
      final after = (await DataTransferService(
        db,
      ).readSnapshot()).toJson()['dayLogs'];
      expect(after, before);
      expect(await db.cycleDayLogs.count().getSingle(), 5);
      await db.close();
    });
  });
}
