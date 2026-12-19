import '../../services/security/app_lock_service.dart';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../services/backup/backup_service.dart';
import '../../services/backup/user_file_access.dart' show ExportStaging;
import '../../services/recovery/file_operation_lock.dart';
import '../../services/recovery/recovery_service.dart';
import '../../services/security/data_deletion_service.dart';
import '../../services/security/secure_key_service.dart';
import 'database_encryption.dart';

/// File name of the on-device database. SQLite may create `-journal`,
/// `-wal` and `-shm` files next to it, so it always lives in its own
/// directory and that whole directory is excluded from OS backups.
const dbFileName = 'flow_safe.sqlite';

/// Directory (under Application Support) that holds all health records.
const dataDirName = 'flowsafe_data';

const _sqliteSidecarSuffixes = ['-journal', '-wal', '-shm'];

/// The database plus the two files an interrupted encryption can leave
/// (see `DatabaseEncryption.recoverInterruptedMigration`). Any of them can
/// hold the only copy of the records, so they always move together.
/// Ordered so the main file moves last.
const _primarySuffixes = ['.encrypting', '.plaintext-old', ''];

List<String> _familyNames(String fileName) => [
  for (final primary in _primarySuffixes)
    for (final side in _sqliteSidecarSuffixes) '$fileName$primary$side',
  for (final primary in _primarySuffixes) '$fileName$primary',
];

/// Whether [dir] holds the database or a file from an interrupted
/// encryption of it.
Future<bool> hasDatabaseFiles(
  Directory dir, {
  String fileName = dbFileName,
}) async {
  for (final primary in _primarySuffixes) {
    if (await File(p.join(dir.path, '$fileName$primary')).exists()) {
      return true;
    }
  }
  return false;
}

final _ownDatabaseFile = RegExp(
  r'^flow_safe\.sqlite'
  r'(\.encrypting|\.plaintext-old|\.unreadable-\d+)?'
  r'(-journal|-wal|-shm)?$',
);

/// Whether [fileName] is exactly one of the names FlowSafe gives its
/// database, SQLite side files and conversion leftovers. Anything else that
/// merely starts with the same text is not FlowSafe's.
bool isOwnDatabaseFile(String fileName) => _ownDatabaseFile.hasMatch(fileName);

/// Opens the encrypted on-device database lazily, after the data directory
/// has been prepared, any legacy database has been moved into it, and any
/// unencrypted database has been converted (see [DatabaseEncryption]).
///
/// If the database cannot be opened securely this throws a
/// [DatabaseOpenException]; it never opens an unencrypted database.
LazyDatabase openFlowSafeDatabase(
  DeviceKeyStore keyStore, {
  AppLockStore? appLock,
  Future<void> Function()? onResumedDeletion,
}) {
  return LazyDatabase(
    () => FileOperationLock.run(
      () => _open(keyStore, appLock, onResumedDeletion),
    ),
  );
}

Future<QueryExecutor> _open(
  DeviceKeyStore keyStore,
  AppLockStore? appLock,
  Future<void> Function()? onResumedDeletion,
) async {
  // A "delete all data" that was interrupted is finished before anything
  // is opened, so deleted data can never come back.
  await DataDeletionService.finishPendingDeletion(
    await flowSafeDataDirectory(),
    keyStore,
    legacyDirectory: getApplicationDocumentsDirectory,
    appLock: appLock,
    onCommitted: onResumedDeletion,
  );
  final dataDir = await flowSafeDataDirectory();
  // Plain-text export copies left by an interrupted save go next, even if
  // the checks below stop the app from opening.
  final documents = await getApplicationDocumentsDirectory();
  if (!await ExportStaging.cleanUp(documents)) {
    // Retried at every launch. There is no screen yet to say so; the
    // folder is excluded from iCloud backup on iOS (checked just below).
    // No file names or contents are logged.
    debugPrint('FlowSafe: an export copy could not be removed yet');
  }
  // On iOS the exclusion is a per-folder flag. Never write health records
  // to a folder that might be copied to iCloud, and never move them around
  // before that is confirmed. Documents is excluded too: the system file
  // dialog stages exports there, and a pre-v3 database copy may still be
  // there.
  if (Platform.isIOS &&
      (!await excludeFromDeviceBackup(dataDir) ||
          !await excludeFromDeviceBackup(documents))) {
    throw const DatabaseStorageProtectionException();
  }
  // A recovery move that was interrupted is finished before anything else
  // looks at the database files, so a main database is never opened
  // without the side files that belong to it. If that can't be done, or
  // what is waiting can't be proved safe, nothing opens.
  try {
    await RecoveryService(
      dataDirectory: flowSafeDataDirectory,
      legacyDirectory: getApplicationDocumentsDirectory,
    ).finishInterrupted(holdingLock: true);
  } on RecoveryStateException {
    throw const DatabaseMigrationException('recovery-pending');
  } on FileSystemException {
    throw const DatabaseMigrationException('recovery-pending');
  }
  await BackupService.purgeStaleRecoveryFiles(dataDir);
  final file = await _prepareDatabaseFile();
  final hexKey = await DatabaseEncryption.prepareWithRetry(file, keyStore);
  DatabaseEncryption.rememberOpenKey(hexKey);
  return NativeDatabase.createInBackground(
    file,
    setup: (db) => DatabaseEncryption.applyKey(db, hexKey),
  );
}

/// The private, backup-excluded directory for health records, the database
/// key's companions (recovery snapshots) and nothing else.
Future<Directory> flowSafeDataDirectory() async {
  final support = await getApplicationSupportDirectory();
  final dataDir = Directory(p.join(support.path, dataDirName));
  await dataDir.create(recursive: true);
  await excludeFromDeviceBackup(dataDir);
  return dataDir;
}

Future<File> _prepareDatabaseFile() async {
  final dataDir = await flowSafeDataDirectory();

  // Before v3 the database lived in the app's Documents directory, which
  // iOS backs up to iCloud by default.
  final legacyDir = await getApplicationDocumentsDirectory();
  try {
    await relocateLegacyDatabase(from: legacyDir, to: dataDir);
  } on FileSystemException catch (e) {
    // The move was rolled back, so the legacy files are whole where they
    // were (including any left by an interrupted encryption, which the
    // encryption step recovers next to the main file). On Android that
    // folder is private and never backed up, so keep using it and try again
    // on the next launch. On iOS it can be copied to iCloud, so nothing is
    // opened there. Only the error kind is logged.
    debugPrint(
      'FlowSafe: database relocation failed (${e.osError?.errorCode})',
    );
    if (Platform.isIOS ||
        !await hasDatabaseFiles(legacyDir) ||
        await hasSidecarFiles(dataDir)) {
      throw const DatabaseMigrationException('relocate');
    }
    return File(p.join(legacyDir.path, dbFileName));
  } on RelocationIncompleteException {
    // Some files are in each place. Opening either half could lose
    // committed records, so don't open anything; the next try finishes
    // the move.
    throw const DatabaseMigrationException('relocate');
  }
  return File(p.join(dataDir.path, dbFileName));
}

enum RelocationResult {
  /// No legacy database was found.
  nothingToMove,

  /// The legacy database (and any sidecar files) now live in the target.
  moved,

  /// Both locations already hold a database. Neither is touched, so no
  /// records can be overwritten; the legacy copy is left for recovery.
  keptBoth,
}

/// A legacy move failed and could not be rolled back, so the database and
/// its side files are split between two folders.
class RelocationIncompleteException implements Exception {
  const RelocationIncompleteException();
}

/// Moves a legacy database, any files left by an interrupted encryption,
/// and all their SQLite side files from [from] into [to], using same-volume
/// renames (atomic per file).
///
/// A durable `<name>.relocating` marker is written in [to] before the first
/// file moves and removed after the last. It tells the next launch that
/// files in both folders are one database part-way through a move, not
/// two separate databases:
///
/// * with the marker, the move is finished, whatever is where;
/// * without it, files in both folders are two databases and neither is
///   touched ([RelocationResult.keptBoth]);
/// * if both folders hold the same file name, it is impossible to tell
///   which is current, so [RelocationIncompleteException] is thrown;
/// * if a rename fails, every family file in [to] is moved back, the
///   marker is removed and the [FileSystemException] is rethrown;
/// * if moving back fails too, the marker stays (so the next launch
///   finishes the move) and [RelocationIncompleteException] is thrown.
///
/// After [RelocationIncompleteException] nothing may be opened. Nothing is
/// ever deleted or overwritten.
Future<RelocationResult> relocateLegacyDatabase({
  required Directory from,
  required Directory to,
  String fileName = dbFileName,
}) async {
  if (p.equals(from.path, to.path)) return RelocationResult.nothingToMove;
  final marker = File(p.join(to.path, '$fileName.relocating'));
  final resuming = await marker.exists();
  if (!await hasDatabaseFiles(from, fileName: fileName) &&
      !await hasSidecarFiles(from, fileName: fileName)) {
    // Nothing left to move; a marker means the last move finished just
    // before the app stopped.
    if (resuming) await marker.delete();
    if (!resuming && await hasSidecarFiles(to, fileName: fileName)) {
      // Side files with no database beside them (for example a WAL) may
      // hold committed records. Treating this as a new install would hide
      // them, so nothing is opened until that is resolved.
      throw const RelocationIncompleteException();
    }
    return RelocationResult.nothingToMove;
  }
  if (!await hasDatabaseFiles(from, fileName: fileName) && !resuming) {
    // Only side files (such as a WAL) are left in the old folder and no
    // marker says a move was under way. They may hold committed records
    // that belong to a database elsewhere, so nothing is opened until
    // that is resolved.
    throw const RelocationIncompleteException();
  }
  if (!resuming && await hasDatabaseFiles(to, fileName: fileName)) {
    // A main database in the target is a separate, working database.
    // Only conversion files there (no main) can't be told apart from a
    // move that was interrupted before this marker existed, so nothing is
    // moved, discarded or opened until that is resolved.
    if (await File(p.join(to.path, fileName)).exists()) {
      return RelocationResult.keptBoth;
    }
    throw const RelocationIncompleteException();
  }

  await to.create(recursive: true);
  final names = _familyNames(fileName);
  for (final name in names) {
    if (await File(p.join(from.path, name)).exists() &&
        await File(p.join(to.path, name)).exists()) {
      throw const RelocationIncompleteException();
    }
  }
  if (!resuming) {
    final tmp = File('${marker.path}.tmp');
    await tmp.writeAsString('flowsafe-relocate-v1', flush: true);
    await tmp.rename(marker.path);
  }
  try {
    for (final name in names) {
      final f = File(p.join(from.path, name));
      if (await f.exists()) await f.rename(p.join(to.path, name));
    }
  } on FileSystemException {
    try {
      for (final name in names.reversed) {
        final moved = File(p.join(to.path, name));
        if (await moved.exists()) await moved.rename(p.join(from.path, name));
      }
      await marker.delete();
    } on FileSystemException {
      throw const RelocationIncompleteException();
    }
    rethrow;
  }
  await marker.delete();
  return RelocationResult.moved;
}

/// Whether [dir] holds SQLite side files (of the database or of an
/// interrupted encryption) without any of the files they belong to.
Future<bool> hasSidecarFiles(
  Directory dir, {
  String fileName = dbFileName,
}) async {
  if (await hasDatabaseFiles(dir, fileName: fileName)) return false;
  for (final name in _familyNames(fileName)) {
    if (await File(p.join(dir.path, name)).exists()) return true;
  }
  return false;
}

const _backupChannel = MethodChannel('flowsafe/backup_exclusion');

/// Marks [dir] as excluded from iCloud/computer backups and device-to-device
/// migration on iOS. Re-applied on every launch because iOS can drop the
/// flag when a directory is restored or recreated.
///
/// Android needs no runtime call: `android:allowBackup="false"` plus the
/// data-extraction rules in the manifest exclude all app data from cloud
/// backup and device transfer.
///
/// Returns whether the exclusion is known to be in place.
Future<bool> excludeFromDeviceBackup(Directory dir) async {
  if (!Platform.isIOS) return Platform.isAndroid;
  try {
    final ok = await _backupChannel.invokeMethod<bool>('excludeFromBackup', {
      'path': dir.path,
    });
    return ok ?? false;
  } on PlatformException catch (e) {
    debugPrint('FlowSafe: backup exclusion failed (${e.code})');
    return false;
  } on MissingPluginException {
    debugPrint('FlowSafe: backup exclusion channel missing');
    return false;
  }
}
