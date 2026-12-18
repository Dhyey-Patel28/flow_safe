import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flow_safe/services/backup/backup_codec.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Vectors in test/fixtures/crypto were produced by tool/flowsafe_backup.py
/// with pyca/cryptography (OpenSSL), an implementation independent of the
/// Dart code under test. pyca's Argon2id was itself checked against the
/// RFC 9106 test vector before generating them.
void main() {
  final fixtures = p.join('test', 'fixtures', 'crypto');
  final vectors =
      jsonDecode(File(p.join(fixtures, 'vectors.json')).readAsStringSync())
          as Map<String, dynamic>;
  List<int> hex(String s) => [
    for (var i = 0; i < s.length; i += 2)
      int.parse(s.substring(i, i + 2), radix: 16),
  ];

  const fast = BackupCodec(
    kdfParams: KdfParams(memoryKiB: 8192, passes: 1, lanes: 1),
  );
  final payload = utf8.encode('{"hello":"world 🌸"}');

  group('matches the independent pyca/OpenSSL implementation', () {
    for (final c
        in (vectors['argon2id'] as List).cast<Map<String, dynamic>>()) {
      test(
        'Argon2id m=${c['memoryKiB']} t=${c['passes']} p=${c['lanes']}',
        () async {
          final key = await BackupCodec.deriveArgon2idKey(
            utf8.encode(c['password'] as String),
            hex(c['salt'] as String),
            KdfParams(
              memoryKiB: c['memoryKiB'] as int,
              passes: c['passes'] as int,
              lanes: c['lanes'] as int,
            ),
          );
          expect(key, hex(c['key'] as String));
        },
      );
    }

    test('AES-256-GCM with associated data', () async {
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

    test('opens a backup written by the Python reference tool', () async {
      final file = File(
        p.join(fixtures, 'python_made.flowsafe'),
      ).readAsBytesSync();
      final clear = await const BackupCodec().decryptWithPassword(
        file,
        'correct horse battery staple',
      );
      expect(
        clear,
        File(p.join(fixtures, 'python_made_payload.json')).readAsBytesSync(),
      );
    });

    test(
      'the Python reference tool opens a backup written by the app',
      () async {
        final python = await _pythonWithPyca();
        if (python == null) {
          markTestSkipped('python with pyca/cryptography not available');
          return;
        }
        final dir = Directory.systemTemp.createTempSync('flowsafe_interop');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File(p.join(dir.path, 'dart_made.flowsafe'))
          ..writeAsBytesSync(
            await const BackupCodec().encryptWithPassword(
              payload,
              'pässwörd ✓',
            ),
          );
        final result = await Process.run(
          python,
          [p.absolute('tool', 'flowsafe_backup.py'), 'decrypt', file.path],
          workingDirectory: dir.path,
          environment: {
            'FLOWSAFE_PASSWORD': 'pässwörd ✓',
            'PYTHONIOENCODING': 'utf-8',
          },
          stdoutEncoding: utf8,
        );
        expect(result.exitCode, 0, reason: '${result.stderr}');
        expect(result.stdout, utf8.decode(payload));
      },
    );
  });

  group('round trips', () {
    test('password backup', () async {
      final file = await fast.encryptWithPassword(payload, 'secret');
      expect(await fast.decryptWithPassword(file, 'secret'), payload);
    });

    test('fresh salt and nonce every time', () async {
      final a = await fast.encryptWithPassword(payload, 'secret');
      final b = await fast.encryptWithPassword(payload, 'secret');
      expect(a, isNot(b));
    });

    test('device-key recovery snapshot', () async {
      final deviceKey = List<int>.generate(32, (i) => i);
      final file = await fast.encryptWithDeviceKey(payload, deviceKey);
      expect(await fast.decryptWithDeviceKey(file, deviceKey), payload);
      await expectLater(
        fast.decryptWithDeviceKey(file, List<int>.filled(32, 9)),
        _fails(BackupErrorKind.wrongPasswordOrDamaged),
      );
      await expectLater(
        fast.decryptWithPassword(file, 'anything'),
        _fails(BackupErrorKind.otherDevice),
      );
    });
  });

  group('rejects bad files with the right reason', () {
    late Uint8List good;
    setUpAll(
      () async => good = await fast.encryptWithPassword(payload, 'secret'),
    );

    Uint8List mutate(void Function(Uint8List b) f) =>
        Uint8List.fromList(good)..apply(f);

    test('wrong password', () {
      expect(
        fast.decryptWithPassword(good, 'Secret'),
        _fails(BackupErrorKind.wrongPasswordOrDamaged),
      );
    });

    test('flipped ciphertext byte', () {
      final bad = mutate((b) => b[b.length - 20] ^= 1);
      expect(
        fast.decryptWithPassword(bad, 'secret'),
        _fails(BackupErrorKind.wrongPasswordOrDamaged),
      );
    });

    test('flipped tag byte', () {
      final bad = mutate((b) => b[b.length - 1] ^= 1);
      expect(
        fast.decryptWithPassword(bad, 'secret'),
        _fails(BackupErrorKind.wrongPasswordOrDamaged),
      );
    });

    test('tampered header (salt) is caught by the associated data', () {
      final bad = mutate((b) => b[25] ^= 1);
      expect(
        fast.decryptWithPassword(bad, 'secret'),
        _fails(BackupErrorKind.wrongPasswordOrDamaged),
      );
    });

    test('weakened KDF parameters are caught by the associated data', () {
      final bad = mutate((b) => ByteData.sublistView(b).setUint32(14, 2));
      expect(
        fast.decryptWithPassword(bad, 'secret'),
        _fails(BackupErrorKind.wrongPasswordOrDamaged),
      );
    });

    test('absurd KDF memory is refused before running the KDF', () {
      final bad = mutate(
        (b) => ByteData.sublistView(b).setUint32(10, 0xFFFFFFFF),
      );
      expect(
        fast.decryptWithPassword(bad, 'secret'),
        _fails(BackupErrorKind.damaged),
      );
    });

    test('not a FlowSafe file', () {
      expect(
        fast.decryptWithPassword(
          Uint8List.fromList(utf8.encode('date,flow\n')),
          'x',
        ),
        _fails(BackupErrorKind.notFlowSafe),
      );
      expect(
        fast.decryptWithPassword(Uint8List(0), 'x'),
        _fails(BackupErrorKind.notFlowSafe),
      );
    });

    test('truncated file', () {
      expect(
        fast.decryptWithPassword(Uint8List.sublistView(good, 0, 40), 'secret'),
        _fails(BackupErrorKind.damaged),
      );
    });

    test('newer format version', () {
      final bad = mutate((b) => b[8] = 2);
      expect(
        fast.decryptWithPassword(bad, 'secret'),
        _fails(BackupErrorKind.newerVersion),
      );
    });

    test('header check works without a password', () {
      expect(() => fast.checkHeader(good), returnsNormally);
      expect(
        () => fast.checkHeader(mutate((b) => b[0] = 0)),
        throwsA(
          isA<BackupException>().having(
            (e) => e.kind,
            'kind',
            BackupErrorKind.notFlowSafe,
          ),
        ),
      );
    });
  });
}

Matcher _fails(BackupErrorKind kind) =>
    throwsA(isA<BackupException>().having((e) => e.kind, 'kind', kind));

extension on Uint8List {
  void apply(void Function(Uint8List b) f) => f(this);
}

Future<String?> _pythonWithPyca() async {
  for (final exe in ['python', 'python3']) {
    try {
      final r = await Process.run(exe, [
        '-c',
        'import cryptography.hazmat.primitives.kdf.argon2',
      ], workingDirectory: Directory.systemTemp.path);
      if (r.exitCode == 0) return exe;
    } on ProcessException {
      continue;
    }
  }
  return null;
}
