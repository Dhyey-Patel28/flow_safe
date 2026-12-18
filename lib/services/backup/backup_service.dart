import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../data/local_db/database_encryption.dart';
import '../../data/local_db/date_utils_local.dart';
import '../security/secure_key_service.dart';
import 'backup_codec.dart';
import 'csv_export.dart';
import 'data_snapshot.dart';
import 'data_transfer_service.dart';
import 'password_feedback.dart';

/// User-facing backup operations. Every byte that leaves the app goes
/// through here and only when the person asks for it.
class BackupService {
  BackupService({
    required DataTransferService transfer,
    required DeviceKeyStore keyStore,
    required Future<Directory> Function() dataDirectory,
    BackupCodec codec = const BackupCodec(),
    DateTime Function()? clock,
  }) : _transfer = transfer,
       _keyStore = keyStore,
       _dataDirectory = dataDirectory,
       _codec = codec,
       _clock = clock ?? DateTime.now;

  final DataTransferService _transfer;
  final DeviceKeyStore _keyStore;
  final Future<Directory> Function() _dataDirectory;
  final BackupCodec _codec;
  final DateTime Function() _clock;

  /// How long a restore can be undone. After that the private copy of the
  /// earlier data is destroyed, so it never lingers on the phone.
  static const undoWindow = Duration(hours: 24);

  static const _recoveryDirName = 'recovery';
  static const _pendingPrefix = 'pending-';
  static const _undoPrefix = 'undo-';
  static const _ext = '.fsrecovery';

  /// Recovery operations never overlap: each waits for the previous one.
  Future<void> _queue = Future.value();

  Future<T> _serially<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  String suggestedFileName(String extension) =>
      'FlowSafe-${DateUtilsLocal.toIsoDate(_clock())}.$extension';

  Future<Uint8List> exportEncrypted(String password) async {
    if (!PasswordFeedback.check(password).acceptable) {
      throw ArgumentError('password too weak');
    }
    final snapshot = await _transfer.readSnapshot();
    return _codec.encryptWithPassword(snapshot.toJsonBytes(), password);
  }

  Future<Uint8List> exportJson() async => Uint8List.fromList(
    (await _transfer.readSnapshot()).toJsonBytes(pretty: true),
  );

  Future<Uint8List> exportCsv() async =>
      Uint8List.fromList(CsvExport.encode(await _transfer.readSnapshot()));

  /// Header check only: rejects non-backups before asking for a password.
  void checkBackupFile(Uint8List file) => _codec.checkHeader(file);

  /// Decrypts and fully validates a backup without changing anything.
  Future<DataSnapshot> openBackup(Uint8List file, String password) async {
    final clear = await _codec.decryptWithPassword(file, password);
    return DataSnapshot.fromJsonBytes(clear);
  }

  Future<RestorePreview> preview(DataSnapshot incoming) async =>
      _transfer.preview(incoming, await _transfer.readSnapshot());

  /// Restores [incoming] in one transaction, keeping an encrypted copy of
  /// the current data so the restore can be undone for [undoWindow].
  ///
  /// Every copy is tied to one restore by its id:
  ///
  /// * the copy is first written as `pending-<id>`, and the restore
  ///   transaction records `<id>` in the database;
  /// * after the commit it becomes `undo-<id>` and older copies are
  ///   destroyed;
  /// * Undo is offered only for the copy whose id the database holds, and
  ///   the undo transaction clears that id, so a copy can never be applied
  ///   twice and an older copy can never stand in for a newer restore.
  ///
  /// If the app dies anywhere in between, [_settle] sorts it out on the next
  /// recovery call.
  Future<RestoreResult> restore(DataSnapshot incoming, RestoreMode mode) =>
      _serially(() async {
        await _settle();
        final current = await _transfer.readSnapshot();
        final key = await _deviceKey();
        final sealed = await _codec.encryptWithDeviceKey(
          current.toJsonBytes(),
          key,
        );
        final id = _newRestoreId();
        final pending = File(
          p.join((await _recoveryDir()).path, '$_pendingPrefix$id$_ext'),
        );
        await _writeAtomically(pending, sealed);
        final RestoreResult result;
        try {
          result = await _transfer.apply(incoming, mode, restoreId: id);
        } catch (_) {
          // The transaction rolled back: nothing changed, and the earlier
          // undo copy is still valid.
          await _tryShred(pending);
          rethrow;
        }
        // Committed. Tidying up can't undo that, so a failure here is left
        // for [_settle] instead of being reported as a failed restore.
        try {
          await _settle();
        } catch (_) {}
        return result;
      });

  /// When the current undo copy expires, or null if there is none. An
  /// expired or orphaned copy is destroyed on the spot.
  Future<DateTime?> undoExpiresAt() =>
      _serially(_currentUndo).then((u) => u?.expires);

  Future<bool> hasUndo() async => await undoExpiresAt() != null;

  /// Puts back exactly what was on the device before the last restore,
  /// including whether onboarding had been finished.
  Future<RestoreResult> undoLastRestore() => _serially(() async {
    final undo = await _currentUndo();
    if (undo == null) {
      throw const BackupException(BackupErrorKind.undoExpired);
    }
    final key = await _deviceKey();
    final clear = await _codec.decryptWithDeviceKey(
      await undo.file.readAsBytes(),
      key,
    );
    final result = await _transfer.apply(
      DataSnapshot.fromJsonBytes(clear),
      RestoreMode.replace,
      exactSettings: true,
    );
    // The undo committed and cleared the id, so this copy is no longer
    // usable even if removing it fails.
    await _tryShred(undo.file);
    return result;
  });

  Future<void> discardUndo() => _serially(() async {
    await _settle();
    for (final f in await _recoveryFiles(_undoPrefix)) {
      await _shred(f);
    }
  });

  /// Runs at every launch, before the database opens: destroys expired
  /// copies and half-written or unknown files. Copies that are still
  /// valid by age are left for [_settle], which checks them against the
  /// database.
  static Future<void> purgeStaleRecoveryFiles(
    Directory dataDir, {
    DateTime? now,
  }) async {
    final dir = Directory(p.join(dataDir.path, _recoveryDirName));
    if (!await dir.exists()) return;
    await for (final e in dir.list(followLinks: false)) {
      if (e is! File) continue;
      final stale =
          _idOf(p.basename(e.path)) == null ||
          _expiry(await e.lastModified(), now ?? DateTime.now()) == null;
      if (stale) await _tryShred(e);
    }
  }

  /// A copy written more than a few minutes "in the future" means the clock
  /// was moved back after it was written. Its age can't be trusted, so it
  /// is treated as expired rather than kept indefinitely.
  static DateTime? _expiry(DateTime written, DateTime now) {
    if (written.isAfter(now.add(const Duration(minutes: 5)))) return null;
    final expires = written.add(undoWindow);
    return now.isBefore(expires) ? expires : null;
  }

  /// The restore id in a recovery file name, or null for any other file.
  static String? _idOf(String name) {
    for (final prefix in [_pendingPrefix, _undoPrefix]) {
      if (name.startsWith(prefix) && name.endsWith(_ext)) {
        final id = name.substring(prefix.length, name.length - _ext.length);
        if (RegExp(r'^[0-9a-f]{32}$').hasMatch(id)) return id;
      }
    }
    return null;
  }

  /// Makes the files match the database: the copy for the committed restore
  /// is kept as `undo-<id>`; every other copy is destroyed.
  Future<void> _settle() async {
    final committed = await _transfer.committedRestoreId();
    for (final f in await _recoveryFiles(_pendingPrefix)) {
      if (committed != null && _idOf(p.basename(f.path)) == committed) {
        final target = File(
          p.join(p.dirname(f.path), '$_undoPrefix$committed$_ext'),
        );
        if (await target.exists()) await _shred(target);
        await f.rename(target.path);
      } else {
        await _tryShred(f);
      }
    }
    for (final f in await _recoveryFiles(_undoPrefix)) {
      if (_idOf(p.basename(f.path)) != committed) await _tryShred(f);
    }
  }

  Future<({File file, DateTime expires})?> _currentUndo() async {
    await _settle();
    final committed = await _transfer.committedRestoreId();
    if (committed == null) return null;
    final file = File(
      p.join((await _recoveryDir()).path, '$_undoPrefix$committed$_ext'),
    );
    if (!await file.exists()) return null;
    final expires = _expiry(await file.lastModified(), _clock());
    if (expires == null) {
      await _tryShred(file);
      return null;
    }
    return (file: file, expires: expires);
  }

  Future<List<File>> _recoveryFiles(String prefix) async {
    final dir = await _recoveryDir();
    return [
      await for (final e in dir.list(followLinks: false))
        if (e is File &&
            p.basename(e.path).startsWith(prefix) &&
            _idOf(p.basename(e.path)) != null)
          e,
    ];
  }

  /// Renames the copy out of the recognised name pattern first (atomic),
  /// then overwrites and deletes it. If overwriting or deleting fails, the
  /// renamed file is never offered for undo again (its fresh modification
  /// time can't revive it), and launch clean-up removes it as unknown.
  static Future<void> _shred(File f) async {
    final discarded = f.path.endsWith('.discard')
        ? f
        : await f.rename('${f.path}.discard');
    await DatabaseEncryption.overwriteWithZeros(discarded);
    await discarded.delete();
  }

  static Future<void> _tryShred(File f) async {
    try {
      if (await f.exists()) await _shred(f);
    } catch (_) {}
  }

  static String _newRestoreId() {
    final r = Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        r.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  /// The key of the database that is open right now. Only database setup
  /// may create a key: making one here would protect the undo snapshot with
  /// a key the open database doesn't use, and replace the stored key so the
  /// existing database could never be unlocked again. For the same reason a
  /// stored key that differs from the one the database was opened with is
  /// refused.
  Future<Uint8List> _deviceKey() async {
    final Uint8List? key;
    try {
      key = await _keyStore.readDatabaseKey();
    } on KeyStoreException catch (e) {
      throw BackupException(BackupErrorKind.deviceKeyUnavailable, e.reason);
    }
    if (key == null) {
      throw const BackupException(
        BackupErrorKind.deviceKeyUnavailable,
        'no device key',
      );
    }
    if (!DatabaseEncryption.matchesOpenDatabaseKey(key)) {
      throw const BackupException(
        BackupErrorKind.deviceKeyUnavailable,
        'stored key differs from the open database key',
      );
    }
    return key;
  }

  Future<Directory> _recoveryDir() async {
    final dir = Directory(
      p.join((await _dataDirectory()).path, _recoveryDirName),
    );
    await dir.create(recursive: true);
    return dir;
  }

  /// Write to a temporary sibling, flush, then rename over the target, so a
  /// crash never leaves a half-written snapshot in place.
  static Future<void> _writeAtomically(File target, List<int> bytes) async {
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(target.path);
  }
}
