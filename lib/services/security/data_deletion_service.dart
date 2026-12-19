import '../recovery/file_operation_lock.dart';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../data/local_db/database_encryption.dart';
import '../../data/local_db/database_location.dart' show isOwnDatabaseFile;
import '../backup/user_file_access.dart' show ExportStaging;
import 'app_lock_service.dart';
import 'secure_key_service.dart';

/// Permanently deletes everything FlowSafe stores on this device: the
/// encrypted database and its side files, restore-undo snapshots, any
/// set-aside unreadable database, any database copy still in the pre-v3
/// location, and the database key.
///
/// Order, so that a crash at any point still ends fully deleted:
///
/// 1. Write a `.delete-pending` marker.
/// 2. Destroy the key. From here on the database is unreadable even if a
///    file survives (crypto-shredding).
/// 3. Overwrite every file with zeros and delete it.
/// 4. Remove the marker.
///
/// On every launch [finishPendingDeletion] runs before the database opens
/// and completes an interrupted deletion.
///
/// Backups the person saved elsewhere are not touched: FlowSafe cannot reach
/// them and they belong to the person.
/// "Delete all data" failed before anything was deleted, so there is
/// nothing for the next launch to finish.
class DeletionNotStartedException implements Exception {
  const DeletionNotStartedException(this.reason);

  /// Never contains user data.
  final String reason;
}

class DataDeletionService {
  const DataDeletionService({
    required this.keyStore,
    required this.dataDirectory,
    this.legacyDirectory,
    this.appLock,
    this.onCommitted,
  });

  final DeviceKeyStore keyStore;

  /// Runs once deletion can no longer be called off (the marker is in
  /// place), e.g. to cancel the daily reminder. Its failure never stops the
  /// deletion.
  final Future<void> Function()? onCommitted;

  /// The app lock's PIN record, removed with everything else: a lock for
  /// data that no longer exists would only get in the way.
  final AppLockStore? appLock;
  final Future<Directory> Function() dataDirectory;

  /// Where databases lived before v3 (the app's Documents directory). A copy
  /// can remain there if moving it failed or both locations held one, and
  /// it would be moved back in on the next launch if it survived deletion.
  final Future<Directory> Function()? legacyDirectory;

  static const markerName = '.delete-pending';
  static const _markerTemp = '.delete-pending.tmp';
  static const _markerContent = 'flowsafe-delete-v1';

  /// The database must already be closed. Throws
  /// [DeletionNotStartedException] if nothing was deleted; any other error
  /// means deletion started and the next launch will finish it.
  ///
  /// The marker is written to a temporary name and renamed into place, so
  /// it either exists complete or not at all: a failure before the rename
  /// can never cause a later launch to delete everything.
  Future<void> deleteEverything() async {
    await FileOperationLock.run(_deleteEverything);
  }

  Future<void> _deleteEverything() async {
    final Directory dir;
    final File temp;
    try {
      dir = await dataDirectory();
      temp = File(p.join(dir.path, _markerTemp));
      await temp.writeAsString(_markerContent, flush: true);
    } catch (e) {
      throw DeletionNotStartedException(e.runtimeType.toString());
    }
    try {
      await temp.rename(p.join(dir.path, markerName));
    } catch (e) {
      if (!await File(p.join(dir.path, markerName)).exists()) {
        try {
          await temp.delete();
        } on FileSystemException {
          // A leftover temporary marker never triggers deletion.
        }
        throw DeletionNotStartedException(e.runtimeType.toString());
      }
    }
    try {
      await onCommitted?.call();
    } catch (_) {}
    await _finish(dir);
  }

  /// Completes a deletion that was interrupted. Returns true if one was.
  ///
  /// Only a complete marker counts. One from FlowSafe before December 2026
  /// contained `1`; an empty or unknown marker was never fully written, so
  /// it is removed and nothing is deleted.
  static Future<bool> finishPendingDeletion(
    Directory dir,
    DeviceKeyStore keyStore, {
    Future<Directory> Function()? legacyDirectory,
    AppLockStore? appLock,
    Future<void> Function()? onCommitted,
  }) async {
    final marker = File(p.join(dir.path, markerName));
    final temp = File(p.join(dir.path, _markerTemp));
    if (await temp.exists()) await temp.delete();
    if (!await marker.exists()) return false;
    final content = (await marker.readAsString()).trim();
    if (content != _markerContent && content != '1') {
      await marker.delete();
      return false;
    }
    // The reminder goes first, so it is not left running if finishing the
    // deletion is interrupted again.
    try {
      await onCommitted?.call();
    } catch (_) {}
    await DataDeletionService(
      keyStore: keyStore,
      dataDirectory: () async => dir,
      legacyDirectory: legacyDirectory,
      appLock: appLock,
    )._finish(dir);
    return true;
  }

  Future<void> _finish(Directory dir) async {
    await keyStore.deleteDatabaseKey();
    if (await keyStore.readDatabaseKey() != null) {
      throw const KeyStoreException('key still present after delete');
    }
    final entries = await dir
        .list(recursive: true, followLinks: false)
        .where((e) => p.basename(e.path) != markerName)
        .toList();
    for (final e in entries) {
      if (e is Link) {
        // Remove the link itself, never what it points to.
        await e.delete();
      } else if (e is File) {
        await DatabaseEncryption.overwriteWithZeros(e);
        await e.delete();
      }
    }
    await for (final e in dir.list()) {
      if (e is Directory) await e.delete(recursive: true);
    }
    await _shredLegacyCopies();
    // The PIN goes with the data. Done before the marker is removed, so if
    // it fails the next launch finishes the job instead of leaving a PIN
    // that guards nothing.
    try {
      await appLock?.clear();
    } on AppLockStorageException catch (e) {
      throw KeyStoreException('lock record: ${e.reason}');
    }
    await File(p.join(dir.path, markerName)).delete();
  }

  /// Only FlowSafe's own files: database files with exactly the names
  /// FlowSafe uses ([isOwnDatabaseFile]) and export copies a file dialog
  /// left behind. Nothing else in Documents is touched, and links are
  /// never followed.
  Future<void> _shredLegacyCopies() async {
    final legacy = await legacyDirectory?.call();
    if (legacy == null || !await legacy.exists()) return;
    final ownFiles = await legacy
        .list(followLinks: false)
        .where((e) => e is File && isOwnDatabaseFile(p.basename(e.path)))
        .cast<File>()
        .toList();
    for (final f in ownFiles) {
      await DatabaseEncryption.overwriteWithZeros(f);
      await f.delete();
    }
    if (!await ExportStaging.cleanUp(legacy)) {
      // Keep the marker so the next launch tries again.
      throw const FileSystemException('An export copy could not be removed');
    }
  }
}
