import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hash;
import 'package:sqlite3/sqlite3.dart' as sql;

import '../../services/security/secure_key_service.dart';

/// Something stopped the database from opening securely. FlowSafe never
/// falls back to unencrypted storage: it stops and explains instead.
sealed class DatabaseOpenException implements Exception {
  const DatabaseOpenException();
}

/// The database is encrypted but this device no longer has its key (for
/// example after the key storage was reset). The file is left untouched.
class DatabaseKeyMissingException extends DatabaseOpenException {
  const DatabaseKeyMissingException();
}

/// The key exists but does not open the database. The file is left
/// untouched.
class DatabaseKeyRejectedException extends DatabaseOpenException {
  const DatabaseKeyRejectedException();
}

/// Converting an existing unencrypted database failed. The original file is
/// kept exactly as it was and conversion is retried on the next launch.
class DatabaseMigrationException extends DatabaseOpenException {
  const DatabaseMigrationException(this.stage);

  /// Which step failed. Never contains user data.
  final String stage;

  @override
  String toString() => 'DatabaseMigrationException($stage)';
}

/// iOS could not confirm that FlowSafe's data folder is excluded from
/// iCloud and computer backups, so FlowSafe doesn't open (or write) the
/// records there.
class DatabaseStorageProtectionException extends DatabaseOpenException {
  const DatabaseStorageProtectionException();
}

/// The secure-storage system itself failed.
class DatabaseKeyStoreException extends DatabaseOpenException {
  const DatabaseKeyStoreException(this.reason);

  final String reason;
}

/// Encryption at rest with SQLite3MultipleCiphers (ChaCha20-Poly1305 per
/// page, the library's default cipher, pinned explicitly).
///
/// The 256-bit key comes from [DeviceKeyStore] and is passed with
/// `PRAGMA hexkey`. It never touches disk in plain form.
///
/// ## Converting an existing unencrypted database
///
/// 1. Check the original (`integrity_check`) and fingerprint every table.
/// 2. Copy it to `<db>.encrypting` and encrypt the copy with `hexrekey`.
/// 3. Re-open the copy with the key; it must pass `integrity_check` and have
///    the same schema version and the same fingerprint.
/// 4. Rename the original to `<db>.plaintext-old`, then the copy into
///    place. The original is only renamed after the copy is verified.
/// 5. Open the result with the key, then overwrite the old plaintext file
///    with zeros and delete it.
///
/// [recoverInterruptedMigration] finishes or rolls back any of these steps
/// after a crash, using only which files exist. At no point is the only
/// copy of the data at risk.
class DatabaseEncryption {
  const DatabaseEncryption._();

  static const cipher = 'chacha20';
  static final _plainHeader = ascii.encode('SQLite format 3\u0000');

  static String encryptingPath(File main) => '${main.path}.encrypting';
  static String plaintextOldPath(File main) => '${main.path}.plaintext-old';

  /// Makes [main] ready to open with encryption and returns the hex key to
  /// open it with. Creates the key for a new install, converts an existing
  /// unencrypted database, and refuses to continue if anything is wrong.
  static Future<String> prepare(File main, DeviceKeyStore keyStore) async {
    Uint8List? key;
    try {
      key = await keyStore.readDatabaseKey();
    } on KeyStoreException catch (e) {
      throw DatabaseKeyStoreException(e.reason);
    }

    await recoverInterruptedMigration(main, key == null ? null : _hex(key));

    if (!await main.exists()) {
      key ??= await _createKey(keyStore);
      return _hex(key);
    }
    if (await isPlaintextSqlite(main)) {
      key ??= await _createKey(keyStore);
      final hexKey = _hex(key);
      await migratePlaintext(main, hexKey);
      return hexKey;
    }
    if (key == null) throw const DatabaseKeyMissingException();
    final hexKey = _hex(key);
    if (!await Isolate.run(() => _opensWithKey(main.path, hexKey))) {
      throw const DatabaseKeyRejectedException();
    }
    return hexKey;
  }

  /// [prepare], retrying a few times when the platform's secure key storage
  /// reports an error, because it can be briefly unavailable (for example
  /// just after the phone starts). Every other problem is reported at once:
  /// repeating will not fix a missing key or a damaged file.
  static Future<String> prepareWithRetry(
    File main,
    DeviceKeyStore keyStore, {
    List<Duration> delays = const [
      Duration(milliseconds: 300),
      Duration(milliseconds: 800),
      Duration(milliseconds: 1500),
    ],
  }) async {
    for (var attempt = 0; ; attempt++) {
      try {
        return await prepare(main, keyStore);
      } on DatabaseKeyStoreException {
        if (attempt >= delays.length) rethrow;
        await Future<void>.delayed(delays[attempt]);
      }
    }
  }

  /// Applies the key on a freshly opened connection and proves it works
  /// before Drift uses it. Throws instead of continuing unencrypted.
  static String? _openKeyFingerprint;

  /// Remembers which key the database now opening uses, as a SHA-256 hash
  /// (never the key itself), so later operations can check they hold the
  /// same key.
  static void rememberOpenKey(String hexKey) =>
      _openKeyFingerprint = hash.sha256.convert(utf8.encode(hexKey)).toString();

  /// Whether [key] is the key the open database was unlocked with. True
  /// when no database was opened through [rememberOpenKey] (tests).
  static bool matchesOpenDatabaseKey(Uint8List key) =>
      _openKeyFingerprint == null ||
      _openKeyFingerprint ==
          hash.sha256.convert(utf8.encode(_hex(key))).toString();

  /// For tests only.
  static void forgetOpenKey() => _openKeyFingerprint = null;

  static void applyKey(sql.Database db, String hexKey) {
    db.execute("PRAGMA cipher = '$cipher'");
    db.execute("PRAGMA hexkey = '$hexKey'");
    try {
      db.select('SELECT count(*) FROM sqlite_master');
    } on sql.SqliteException {
      throw const DatabaseKeyRejectedException();
    }
    final active = db.select('PRAGMA cipher').first.values.first;
    if (active != cipher) throw const DatabaseKeyRejectedException();
  }

  static Future<bool> isPlaintextSqlite(File f) async {
    final raf = await f.open();
    try {
      final head = await raf.read(_plainHeader.length);
      if (head.length < _plainHeader.length) return head.isEmpty;
      for (var i = 0; i < head.length; i++) {
        if (head[i] != _plainHeader[i]) return false;
      }
      return true;
    } finally {
      await raf.close();
    }
  }

  /// SQLite side files belong to one exact database file name. Renaming
  /// the database without them can lose committed records, so a conversion
  /// file that still has any is left alone and reported.
  static Future<void> _refuseIfSidecars(File primary) async {
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      if (await File('${primary.path}$suffix').exists()) {
        throw const DatabaseMigrationException('conversion-sidecars');
      }
    }
  }

  static Future<void> recoverInterruptedMigration(
    File main,
    String? hexKey,
  ) async {
    final tmp = File(encryptingPath(main));
    final old = File(plaintextOldPath(main));
    if (await old.exists()) {
      // The plaintext original may hold committed records only in its own
      // log or journal. Whatever the other files look like, it is never
      // renamed, promoted over or destroyed while such a file exists.
      await _refuseIfSidecars(old);
      if (!await main.exists()) {
        // A log or journal left under the database's own name would be
        // picked up by whatever is renamed into place.
        await _refuseIfSidecars(main);
        if (await tmp.exists()) {
          // Crashed between the two renames: the copy was already verified.
          // Renaming it would leave any write-ahead log or journal of its
          // own behind under the old name, so that state is not guessed at.
          await _refuseIfSidecars(tmp);
          await tmp.rename(main.path);
        } else {
          // Roll back to the untouched original and convert again, unless
          // that would separate it from a log or journal that belongs to it.
          await _refuseIfSidecars(old);
          await old.rename(main.path);
          return;
        }
      }
      // The encrypted database is in place; only cleanup was interrupted.
      // Keep the plaintext copy unless the encrypted one provably opens.
      if (hexKey != null &&
          !await isPlaintextSqlite(main) &&
          await Isolate.run(() => _opensWithKey(main.path, hexKey))) {
        await _shred(old);
        await _deleteSidecars(old.path);
      } else {
        throw const DatabaseMigrationException('cleanup-unverified');
      }
    }
    if (await tmp.exists()) {
      if (!await main.exists()) {
        // An encrypted copy with neither the original nor the database next
        // to it: its other half is somewhere else. Never discard it.
        throw const DatabaseMigrationException('orphaned-copy');
      }
      // Crashed while building or checking the copy; the original is intact.
      await _deleteWithSidecars(tmp);
    }
  }

  static Future<void> migratePlaintext(File main, String hexKey) async {
    final tmp = File(encryptingPath(main));
    final old = File(plaintextOldPath(main));
    final mainPath = main.path, tmpPath = tmp.path;

    final original = await Isolate.run(() => _inspect(mainPath, null));
    if (original == null) {
      throw const DatabaseMigrationException('original-check');
    }

    await _deleteWithSidecars(tmp);
    await main.copy(tmpPath);
    try {
      await Isolate.run(() {
        final db = sql.sqlite3.open(tmpPath);
        try {
          db.execute("PRAGMA cipher = '$cipher'");
          db.execute("PRAGMA hexrekey = '$hexKey'");
        } finally {
          db.close();
        }
      });
    } catch (_) {
      await _deleteWithSidecars(tmp);
      throw const DatabaseMigrationException('encrypt');
    }

    final copy = await Isolate.run(() => _inspect(tmpPath, hexKey));
    if (copy == null ||
        await isPlaintextSqlite(tmp) ||
        copy.userVersion != original.userVersion ||
        copy.fingerprint != original.fingerprint) {
      await _deleteWithSidecars(tmp);
      throw const DatabaseMigrationException('verify');
    }

    await main.rename(old.path);
    await tmp.rename(mainPath);

    if (!await Isolate.run(() => _opensWithKey(mainPath, hexKey))) {
      throw const DatabaseMigrationException('reopen');
    }
    await _shred(old);
    await _deleteSidecars(old.path);
  }

  /// integrity_check + a SHA-256 over every row of every table, or null if
  /// the database is unreadable or damaged.
  static _Inspection? _inspect(String path, String? hexKey) {
    final db = sql.sqlite3.open(path);
    try {
      if (hexKey != null) {
        db.execute("PRAGMA cipher = '$cipher'");
        db.execute("PRAGMA hexkey = '$hexKey'");
      }
      final integrity = db.select('PRAGMA integrity_check').first.values.first;
      if (integrity != 'ok') return null;
      final digest = AccumulatorSink<hash.Digest>();
      final sink = hash.sha256.startChunkedConversion(digest);
      final tables = db.select(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%' ORDER BY name",
      );
      for (final t in tables) {
        final name = t['name'] as String;
        sink.add(utf8.encode('table:$name\n'));
        for (final row in db.select('SELECT * FROM "$name" ORDER BY rowid')) {
          sink.add(
            utf8.encode(
              '${jsonEncode(row.values.map((v) => v is Uint8List ? base64Encode(v) : v).toList())}\n',
            ),
          );
        }
      }
      sink.close();
      return _Inspection(
        userVersion: db.select('PRAGMA user_version').first.values.first as int,
        fingerprint: digest.events.single.toString(),
      );
    } on sql.SqliteException {
      return null;
    } finally {
      db.close();
    }
  }

  static bool _opensWithKey(String path, String hexKey) {
    final db = sql.sqlite3.open(path);
    try {
      db.execute("PRAGMA cipher = '$cipher'");
      db.execute("PRAGMA hexkey = '$hexKey'");
      db.select('SELECT count(*) FROM sqlite_master');
      return db.select('PRAGMA quick_check').first.values.first == 'ok';
    } on sql.SqliteException {
      return false;
    } finally {
      db.close();
    }
  }

  static Future<Uint8List> _createKey(DeviceKeyStore keyStore) async {
    try {
      return await keyStore.createDatabaseKey();
    } on KeyStoreException catch (e) {
      throw DatabaseKeyStoreException(e.reason);
    }
  }

  /// Best-effort overwrite with zeros before deleting. On flash storage the
  /// controller may keep old blocks, so this reduces rather than guarantees
  /// erasure; the device's own file-based encryption covers the rest.
  static Future<void> _shred(File f) async {
    if (!await f.exists()) return;
    await overwriteWithZeros(f);
    await f.delete();
  }

  /// Overwrites every byte of [f] in place without changing its length.
  static Future<void> overwriteWithZeros(File f) async {
    final length = await f.length();
    final raf = await f.open(mode: FileMode.append);
    try {
      await raf.setPosition(0);
      const chunk = 64 * 1024;
      final zeros = Uint8List(chunk);
      for (var written = 0; written < length; written += chunk) {
        await raf.writeFrom(zeros, 0, math.min(chunk, length - written));
      }
      await raf.flush();
    } finally {
      await raf.close();
    }
  }

  static Future<void> _deleteWithSidecars(File f) async {
    if (await f.exists()) await f.delete();
    await _deleteSidecars(f.path);
  }

  static Future<void> _deleteSidecars(String path) async {
    for (final s in const ['-journal', '-wal', '-shm']) {
      final side = File('$path$s');
      if (await side.exists()) await _shred(side);
    }
  }

  static String _hex(List<int> key) =>
      key.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

class _Inspection {
  const _Inspection({required this.userVersion, required this.fingerprint});

  final int userVersion;
  final String fingerprint;
}

/// Minimal sink for chunked hashing (avoids pulling in package:convert).
class AccumulatorSink<T> implements Sink<T> {
  final events = <T>[];

  @override
  void add(T event) => events.add(event);

  @override
  void close() {}
}
