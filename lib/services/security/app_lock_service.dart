import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../backup/backup_codec.dart';

/// What the app remembers about its lock. Never contains the PIN itself:
/// only a salted Argon2id hash of it, plus the failed-attempt counter.
class AppLockRecord {
  const AppLockRecord({
    required this.salt,
    required this.hash,
    required this.memoryKiB,
    required this.passes,
    this.failedAttempts = 0,
    this.lockedUntilMs,
    this.biometric = false,
  });

  final Uint8List salt;
  final Uint8List hash;
  final int memoryKiB;
  final int passes;
  final int failedAttempts;

  /// Wall-clock milliseconds since the epoch until which no PIN is accepted.
  final int? lockedUntilMs;

  /// Whether a fingerprint or face may also unlock.
  final bool biometric;

  AppLockRecord copyWith({
    int? failedAttempts,
    int? lockedUntilMs,
    bool clearLockedUntil = false,
    bool? biometric,
  }) => AppLockRecord(
    salt: salt,
    hash: hash,
    memoryKiB: memoryKiB,
    passes: passes,
    failedAttempts: failedAttempts ?? this.failedAttempts,
    lockedUntilMs: clearLockedUntil
        ? null
        : (lockedUntilMs ?? this.lockedUntilMs),
    biometric: biometric ?? this.biometric,
  );

  String encode() => jsonEncode({
    'v': 1,
    'salt': base64Encode(salt),
    'hash': base64Encode(hash),
    'mem': memoryKiB,
    'passes': passes,
    'failed': failedAttempts,
    'until': lockedUntilMs,
    'bio': biometric,
  });

  /// Throws [AppLockStorageException] for anything that is not a record this
  /// version wrote, so a damaged record is never mistaken for "no lock".
  static AppLockRecord decode(String text) {
    try {
      final m = jsonDecode(text) as Map<String, dynamic>;
      if (m['v'] != 1) throw const FormatException('version');
      final salt = base64Decode(m['salt'] as String);
      final hash = base64Decode(m['hash'] as String);
      final mem = m['mem'] as int;
      final passes = m['passes'] as int;
      final failed = m['failed'] as int;
      final until = m['until'] as int?;
      if (salt.length != 16 ||
          hash.length != 32 ||
          mem < 1024 ||
          mem > 262144 ||
          passes < 1 ||
          passes > 10 ||
          failed < 0) {
        throw const FormatException('range');
      }
      return AppLockRecord(
        salt: salt,
        hash: hash,
        memoryKiB: mem,
        passes: passes,
        failedAttempts: failed,
        lockedUntilMs: until,
        biometric: m['bio'] == true,
      );
    } on AppLockStorageException {
      rethrow;
    } catch (_) {
      throw const AppLockStorageException('damaged');
    }
  }
}

/// The lock record could not be read, written or understood.
class AppLockStorageException implements Exception {
  const AppLockStorageException(this.reason);

  /// Never contains the PIN.
  final String reason;

  @override
  String toString() => 'AppLockStorageException: $reason';
}

abstract class AppLockStore {
  /// The record, or null when no lock has been set up. Throws
  /// [AppLockStorageException] when storage fails or the record is damaged.
  Future<AppLockRecord?> read();

  Future<void> write(AppLockRecord record);

  Future<void> clear();
}

/// Android Keystore / iOS Keychain, with the same options as the database
/// key store: nothing is silently reset after an error and nothing syncs to
/// another device.
class SecureAppLockStore implements AppLockStore {
  SecureAppLockStore({FlutterSecureStorage? storage, this.keyName = _keyName})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: false),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
              synchronizable: false,
            ),
          );

  static const _keyName = 'flowsafe.app_lock.v1';

  /// Written before the record and removed after it. If the record ever
  /// vanishes while this is still here, the lock is treated as damaged
  /// (closed), never as "no lock".
  static const _markerSuffix = '.expected';

  final FlutterSecureStorage _storage;
  final String keyName;

  @override
  Future<AppLockRecord?> read() async {
    final String? text;
    final String? marker;
    try {
      text = await _storage.read(key: keyName);
      marker = await _storage.read(key: '$keyName$_markerSuffix');
    } catch (e) {
      throw AppLockStorageException('read failed (${e.runtimeType})');
    }
    if (text == null) {
      if (marker != null) throw const AppLockStorageException('missing');
      return null;
    }
    return AppLockRecord.decode(text);
  }

  @override
  Future<void> write(AppLockRecord record) async {
    try {
      // Record first, marker second: an interrupted first setup leaves a
      // usable record or nothing, never a marker with no PIN behind it.
      // Only a first setup can be rolled back. Updating an existing PIN
      // (attempt counts, biometric choice) must never remove it.
      final hadRecord = await _storage.read(key: keyName) != null;
      final hadMarker =
          await _storage.read(key: '$keyName$_markerSuffix') != null;
      await _storage.write(key: keyName, value: record.encode());
      // An existing lock already has its marker, so changing the PIN or an
      // attempt count never depends on writing it again.
      if (hadMarker) return;
      try {
        await _storage.write(key: '$keyName$_markerSuffix', value: '1');
      } catch (_) {
        if (!hadRecord) {
          // Setup failed as a whole, so do not leave a half-set-up PIN
          // behind that would ask for a PIN the person was told was not set.
          try {
            await _storage.delete(key: keyName);
          } catch (_) {}
        }
        rethrow;
      }
    } catch (e) {
      throw AppLockStorageException('write failed (${e.runtimeType})');
    }
  }

  @override
  Future<void> clear() async {
    try {
      // Marker first, so an interrupted removal never leaves a marker alone.
      await _storage.delete(key: '$keyName$_markerSuffix');
      await _storage.delete(key: keyName);
    } catch (e) {
      throw AppLockStorageException('delete failed (${e.runtimeType})');
    }
  }
}

class InMemoryAppLockStore implements AppLockStore {
  AppLockRecord? record;

  /// True once a lock was set up and not removed on purpose.
  bool expected = false;

  /// Makes every call throw, like unreadable storage.
  bool failing = false;

  @override
  Future<AppLockRecord?> read() async {
    if (failing) throw const AppLockStorageException('read failed');
    if (record == null && expected) {
      throw const AppLockStorageException('missing');
    }
    return record;
  }

  @override
  Future<void> write(AppLockRecord r) async {
    if (failing) throw const AppLockStorageException('write failed');
    record = r;
    expected = true;
  }

  @override
  Future<void> clear() async {
    if (failing) throw const AppLockStorageException('delete failed');
    record = null;
    expected = false;
  }
}

enum UnlockOutcome { unlocked, wrong, waiting }

class UnlockResult {
  const UnlockResult._(this.outcome, {this.triesLeft, this.until});

  const UnlockResult.unlocked() : this._(UnlockOutcome.unlocked);

  /// [triesLeft] is how many more wrong PINs are allowed before a wait.
  const UnlockResult.wrong(int triesLeft)
    : this._(UnlockOutcome.wrong, triesLeft: triesLeft);

  const UnlockResult.waiting(DateTime until)
    : this._(UnlockOutcome.waiting, until: until);

  final UnlockOutcome outcome;
  final int? triesLeft;
  final DateTime? until;
}

/// A six-digit PIN that gates the app.
///
/// This is a gate in front of the screens, not encryption: the database key
/// lives in the phone's secure storage and does not depend on the PIN. The
/// PIN stops someone who picks up an unlocked phone and opens FlowSafe.
class AppLockService {
  AppLockService({
    required this.store,
    this.memoryKiB = 16384,
    this.passes = 2,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AppLockStore store;
  final int memoryKiB;
  final int passes;
  final DateTime Function() _now;

  static const pinLength = 6;

  /// Wrong PINs allowed before the first wait.
  static const freeTries = 5;

  /// The longest wait, also the most a changed clock can ever add.
  static const longestWait = Duration(hours: 1);

  /// How long to wait after the [failed]th wrong PIN in a row.
  static Duration waitAfter(int failed) {
    if (failed < freeTries) return Duration.zero;
    return switch (failed) {
      5 => const Duration(seconds: 30),
      6 => const Duration(minutes: 1),
      7 => const Duration(minutes: 5),
      8 => const Duration(minutes: 15),
      _ => longestWait,
    };
  }

  Future<void> _tail = Future.value();

  /// Runs one lock operation at a time, so two quick taps can never both
  /// count as the same attempt or interleave their reads and writes.
  Future<T> _serially<T>(Future<T> Function() action) {
    final next = _tail.then((_) => action());
    _tail = next.then<void>((_) {}, onError: (_) {});
    return next;
  }

  /// The clock the lock uses, so screens count down against the same time.
  DateTime now() => _now();

  Future<bool> isEnabled() async => await store.read() != null;

  Future<AppLockRecord?> read() => store.read();

  /// Why [pin] is a poor choice, or null. Plain words, for the person.
  static String? problemWith(String pin) {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) return 'Use exactly 6 digits.';
    final d = pin.codeUnits;
    if (d.every((c) => c == d.first)) {
      return 'Pick a PIN that is not the same digit repeated.';
    }
    var up = true;
    var down = true;
    for (var i = 1; i < d.length; i++) {
      if (d[i] != d[i - 1] + 1) up = false;
      if (d[i] != d[i - 1] - 1) down = false;
    }
    if (up || down) return 'Pick a PIN that is not a straight run of digits.';
    if (pin.substring(0, 2) * 3 == pin || pin.substring(0, 3) * 2 == pin) {
      return 'Pick a PIN that is not a short pattern repeated.';
    }
    return null;
  }

  /// Sets or replaces the PIN. A new PIN starts with no failed tries and
  /// with fingerprint/face unlock off, so nothing carries over by accident.
  Future<void> setPin(String pin) => _serially(() async {
    final problem = problemWith(pin);
    if (problem != null) throw ArgumentError(problem);
    final salt = _random(16);
    final hash = await _hash(pin, salt, memoryKiB, passes);
    await store.write(
      AppLockRecord(
        salt: salt,
        hash: hash,
        memoryKiB: memoryKiB,
        passes: passes,
      ),
    );
  });

  /// Checks [pin]. The failed try is saved before the check runs, so
  /// closing the app mid-check never gives a free guess.
  Future<UnlockResult> verify(String pin) => _serially(() async {
    final record = await store.read();
    // The screen only asks for a PIN when a lock exists, so a missing record
    // here means something is wrong. Never treat that as a successful unlock.
    if (record == null) throw const AppLockStorageException('missing');

    final now = _now();
    final until = record.lockedUntilMs;
    if (until != null) {
      final wait = DateTime.fromMillisecondsSinceEpoch(until).difference(now);
      if (wait > Duration.zero) {
        if (wait > longestWait) {
          // A clock set far ahead must not lock someone out for good: save
          // the shorter deadline so the wait really ends.
          final fixed = now.add(longestWait);
          await store.write(
            record.copyWith(lockedUntilMs: fixed.millisecondsSinceEpoch),
          );
          return UnlockResult.waiting(fixed);
        }
        return UnlockResult.waiting(now.add(wait));
      }
    }

    final failed = record.failedAttempts + 1;
    final wait = waitAfter(failed);
    await store.write(
      record.copyWith(
        failedAttempts: failed,
        lockedUntilMs: wait == Duration.zero
            ? null
            : now.add(wait).millisecondsSinceEpoch,
        clearLockedUntil: wait == Duration.zero,
      ),
    );

    final candidate = RegExp(r'^\d{6}$').hasMatch(pin)
        ? await _hash(pin, record.salt, record.memoryKiB, record.passes)
        : Uint8List(32);
    if (_same(candidate, record.hash)) {
      await store.write(
        record.copyWith(failedAttempts: 0, clearLockedUntil: true),
      );
      return const UnlockResult.unlocked();
    }
    if (wait > Duration.zero) return UnlockResult.waiting(now.add(wait));
    return UnlockResult.wrong(freeTries - failed);
  });

  /// Fingerprint/face unlock is a convenience on top of the PIN, so it can
  /// only be switched on while a PIN exists.
  Future<void> setBiometric(bool on) => _serially(() async {
    final record = await store.read();
    if (record == null) return;
    await store.write(record.copyWith(biometric: on));
  });

  Future<void> remove() => _serially(store.clear);

  /// Reads the record and, if its wait is longer than any wait can be (a
  /// clock set far ahead), saves the shorter deadline. Returns the record.
  Future<AppLockRecord?> readAndCapWait() => _serially(() async {
    final record = await store.read();
    final until = record?.lockedUntilMs;
    if (record == null || until == null) return record;
    final latest = _now().add(longestWait).millisecondsSinceEpoch;
    if (until <= latest) return record;
    final fixed = record.copyWith(lockedUntilMs: latest);
    await store.write(fixed);
    return fixed;
  });

  static Future<Uint8List> _hash(
    String pin,
    Uint8List salt,
    int memoryKiB,
    int passes,
  ) async {
    final bytes = await BackupCodec.deriveArgon2idKey(
      utf8.encode(pin),
      salt,
      KdfParams(memoryKiB: memoryKiB, passes: passes, lanes: 1),
    );
    return Uint8List.fromList(bytes);
  }

  static Uint8List _random(int n) {
    final r = Random.secure();
    return Uint8List.fromList(List<int>.generate(n, (_) => r.nextInt(256)));
  }

  static bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
