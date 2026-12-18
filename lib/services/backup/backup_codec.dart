import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Why a backup could not be opened. Each maps to a plain-language message.
enum BackupErrorKind {
  notFlowSafe,
  newerVersion,
  damaged,
  wrongPasswordOrDamaged,
  otherDevice,
  invalidContent,

  /// This phone's database key could not be read, so restoring could leave
  /// the existing data unreadable. Nothing was changed.
  deviceKeyUnavailable,

  /// The undo copy was older than [BackupService.undoWindow] and was removed.
  undoExpired,
}

class BackupException implements Exception {
  const BackupException(this.kind, [this.detail]);

  final BackupErrorKind kind;

  /// Developer detail for tests and logs. Never contains user data.
  final String? detail;

  String get userMessage => switch (kind) {
    BackupErrorKind.notFlowSafe =>
      'This file is not a FlowSafe backup. Choose a file that ends in '
          '.flowsafe.',
    BackupErrorKind.newerVersion =>
      'This backup was made by a newer version of FlowSafe. Update the app, '
          'then try again.',
    BackupErrorKind.damaged =>
      'This backup file is damaged or incomplete, so it cannot be opened.',
    BackupErrorKind.wrongPasswordOrDamaged =>
      'That password did not open this backup. Check the password and try '
          'again. If it is definitely right, the file may be damaged.',
    BackupErrorKind.otherDevice =>
      'This is a private recovery file that only works on the device that '
          'made it.',
    BackupErrorKind.invalidContent =>
      'The backup opened, but its contents are not valid FlowSafe data, so '
          'nothing was changed.',
    BackupErrorKind.deviceKeyUnavailable =>
      "FlowSafe couldn't reach the secure storage that protects your data on "
          'this phone, so nothing was changed. Close and reopen FlowSafe, '
          'then try again.',
    BackupErrorKind.undoExpired =>
      'This restore can no longer be undone: either its 24 hours have '
          'passed (going by this phone\'s clock) or its undo copy is no '
          'longer available.',
  };

  @override
  String toString() =>
      'BackupException($kind${detail == null ? '' : ': $detail'})';
}

/// Argon2id cost settings stored in each backup's header.
class KdfParams {
  const KdfParams({
    required this.memoryKiB,
    required this.passes,
    required this.lanes,
  });

  /// 64 MiB, 3 passes, 1 lane: RFC 9106's second recommended profile with
  /// a single lane (the Dart implementation is single-threaded).
  static const v1Default = KdfParams(memoryKiB: 65536, passes: 3, lanes: 1);

  final int memoryKiB;
  final int passes;
  final int lanes;

  /// Bounds checked before running the KDF so a crafted file cannot make
  /// the app allocate unbounded memory or spin for minutes.
  bool get isWithinSafeBounds =>
      memoryKiB >= 8192 &&
      memoryKiB <= 262144 &&
      passes >= 1 &&
      passes <= 10 &&
      lanes >= 1 &&
      lanes <= 8;
}

/// Reads and writes the `.flowsafe` container described in
/// docs/backup-format.md. Algorithms: Argon2id (RFC 9106) and AES-256-GCM,
/// both from package:cryptography and cross-checked against pyca/OpenSSL in
/// test/services/backup_codec_test.dart.
class BackupCodec {
  const BackupCodec({this.kdfParams = KdfParams.v1Default});

  final KdfParams kdfParams;

  static final magic = ascii.encode('FLOWSAFE');
  static const formatVersion = 1;
  static const keySourcePassword = 1;
  static const keySourceDevice = 2;
  static const cipherAes256Gcm = 1;
  static const saltLength = 16;
  static const nonceLength = 12;
  static const _headerLength = 22 + saltLength + nonceLength;
  static const _recoveryInfo = 'flowsafe/recovery-snapshot/v1';

  static final _aes = AesGcm.with256bits(nonceLength: nonceLength);

  /// Password-protected backup for the person to keep anywhere.
  Future<Uint8List> encryptWithPassword(
    List<int> payload,
    String password,
  ) async {
    final salt = _random(saltLength);
    final key = await deriveArgon2idKey(utf8.encode(password), salt, kdfParams);
    return _seal(payload, key, keySourcePassword, kdfParams, salt);
  }

  Future<Uint8List> decryptWithPassword(Uint8List file, String password) async {
    final h = _parseHeader(file);
    if (h.keySource == keySourceDevice) {
      throw const BackupException(BackupErrorKind.otherDevice);
    }
    final key = await deriveArgon2idKey(utf8.encode(password), h.salt, h.kdf);
    return _open(file, h, key);
  }

  /// Checks the header only (no password needed). Lets the UI reject the
  /// wrong kind of file before asking for a password.
  void checkHeader(Uint8List file) {
    final h = _parseHeader(file);
    if (h.keySource == keySourceDevice) {
      throw const BackupException(BackupErrorKind.otherDevice);
    }
  }

  /// App-private recovery snapshot, keyed from the device database key
  /// with HKDF-SHA256 so it needs no password and is useless elsewhere.
  Future<Uint8List> encryptWithDeviceKey(
    List<int> payload,
    List<int> deviceKey,
  ) async {
    final salt = _random(saltLength);
    final key = await _recoveryKey(deviceKey, salt);
    return _seal(
      payload,
      key,
      keySourceDevice,
      const KdfParams(memoryKiB: 0, passes: 0, lanes: 0),
      salt,
    );
  }

  Future<Uint8List> decryptWithDeviceKey(
    Uint8List file,
    List<int> deviceKey,
  ) async {
    final h = _parseHeader(file);
    if (h.keySource != keySourceDevice) {
      throw const BackupException(BackupErrorKind.damaged, 'not a snapshot');
    }
    return _open(file, h, await _recoveryKey(deviceKey, h.salt));
  }

  /// Argon2id, run on a background isolate so the UI stays responsive.
  static Future<List<int>> deriveArgon2idKey(
    List<int> password,
    List<int> salt,
    KdfParams p,
  ) {
    return Isolate.run(() async {
      final algorithm = Argon2id(
        memory: p.memoryKiB,
        iterations: p.passes,
        parallelism: p.lanes,
        hashLength: 32,
      );
      final key = await algorithm.deriveKey(
        secretKey: SecretKey(password),
        nonce: salt,
      );
      return key.extractBytes();
    });
  }

  static Future<List<int>> _recoveryKey(List<int> deviceKey, List<int> salt) {
    return Hkdf(hmac: Hmac.sha256(), outputLength: 32)
        .deriveKey(
          secretKey: SecretKey(deviceKey),
          nonce: salt,
          info: utf8.encode(_recoveryInfo),
        )
        .then((k) => k.extractBytes());
  }

  Future<Uint8List> _seal(
    List<int> payload,
    List<int> key,
    int keySource,
    KdfParams kdf,
    List<int> salt,
  ) async {
    final nonce = _random(nonceLength);
    final header = BytesBuilder()
      ..add(magic)
      ..addByte(formatVersion)
      ..addByte(keySource)
      ..add(_u32(kdf.memoryKiB))
      ..add(_u32(kdf.passes))
      ..addByte(kdf.lanes)
      ..addByte(saltLength)
      ..add(salt)
      ..addByte(cipherAes256Gcm)
      ..addByte(nonceLength)
      ..add(nonce);
    final aad = header.toBytes();
    final box = await _aes.encrypt(
      payload,
      secretKey: SecretKey(key),
      nonce: nonce,
      aad: aad,
    );
    return (BytesBuilder(copy: false)
          ..add(aad)
          ..add(box.cipherText)
          ..add(box.mac.bytes))
        .toBytes();
  }

  Future<Uint8List> _open(Uint8List file, _Header h, List<int> key) async {
    final body = file.sublist(_headerLength);
    if (body.length < 16) {
      throw const BackupException(BackupErrorKind.damaged, 'no tag');
    }
    final box = SecretBox(
      body.sublist(0, body.length - 16),
      nonce: h.nonce,
      mac: Mac(body.sublist(body.length - 16)),
    );
    try {
      final clear = await _aes.decrypt(
        box,
        secretKey: SecretKey(key),
        aad: file.sublist(0, _headerLength),
      );
      return Uint8List.fromList(clear);
    } on SecretBoxAuthenticationError {
      throw const BackupException(BackupErrorKind.wrongPasswordOrDamaged);
    }
  }

  static _Header _parseHeader(Uint8List f) {
    if (f.length < magic.length) {
      throw const BackupException(BackupErrorKind.notFlowSafe);
    }
    for (var i = 0; i < magic.length; i++) {
      if (f[i] != magic[i]) {
        throw const BackupException(BackupErrorKind.notFlowSafe);
      }
    }
    if (f.length < _headerLength + 16) {
      throw const BackupException(BackupErrorKind.damaged, 'truncated');
    }
    final data = ByteData.sublistView(f);
    final version = f[8];
    final keySource = f[9];
    if (version != formatVersion ||
        (keySource != keySourcePassword && keySource != keySourceDevice)) {
      throw const BackupException(BackupErrorKind.newerVersion);
    }
    final kdf = KdfParams(
      memoryKiB: data.getUint32(10),
      passes: data.getUint32(14),
      lanes: f[18],
    );
    if (keySource == keySourcePassword && !kdf.isWithinSafeBounds) {
      throw const BackupException(BackupErrorKind.damaged, 'kdf bounds');
    }
    if (f[19] != saltLength) {
      throw const BackupException(BackupErrorKind.damaged, 'salt length');
    }
    const cipherAt = 20 + saltLength;
    if (f[cipherAt] != cipherAes256Gcm) {
      throw const BackupException(BackupErrorKind.newerVersion, 'cipher');
    }
    if (f[cipherAt + 1] != nonceLength) {
      throw const BackupException(BackupErrorKind.damaged, 'nonce length');
    }
    return _Header(
      keySource: keySource,
      kdf: kdf,
      salt: f.sublist(20, cipherAt),
      nonce: f.sublist(cipherAt + 2, _headerLength),
    );
  }

  static Uint8List _random(int n) {
    final r = Random.secure();
    return Uint8List.fromList(List<int>.generate(n, (_) => r.nextInt(256)));
  }

  static List<int> _u32(int v) =>
      (ByteData(4)..setUint32(0, v)).buffer.asUint8List();
}

class _Header {
  const _Header({
    required this.keySource,
    required this.kdf,
    required this.salt,
    required this.nonce,
  });

  final int keySource;
  final KdfParams kdf;
  final Uint8List salt;
  final Uint8List nonce;
}
