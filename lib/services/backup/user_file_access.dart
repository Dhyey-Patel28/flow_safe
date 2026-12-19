import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/local_db/database_encryption.dart';
import '../../data/local_db/database_location.dart'
    show excludeFromDeviceBackup;

/// The only way FlowSafe reads or writes files outside its private storage:
/// the system's own "Save to…" and "Open" dialogs, started by the person.
abstract class UserFileAccess {
  /// Returns false if the person cancelled.
  Future<bool> save(String suggestedName, Uint8List bytes);

  /// Returns null if the person cancelled.
  Future<Uint8List?> pickOne();
}

class SystemFileAccess implements UserFileAccess {
  const SystemFileAccess();

  @override
  Future<bool> save(String suggestedName, Uint8List bytes) async {
    // On iOS, file_picker 11 first writes the bytes to the app's Documents
    // folder and lets the system copy them from there. It never removes
    // that copy, so FlowSafe does, whether the person saved or cancelled,
    // and at the next launch if the app was closed in between. Documents
    // must be excluded from iCloud backup first, so a copy that survives
    // for a while is never backed up. Android writes straight to the chosen
    // document.
    if (Platform.isIOS &&
        !await excludeFromDeviceBackup(
          await getApplicationDocumentsDirectory(),
        )) {
      throw const FileSystemException('Export staging is not protected');
    }
    return saveWithStaging(
      suggestedName: suggestedName,
      stagesInDocuments: Platform.isIOS,
      documents: getApplicationDocumentsDirectory,
      pick: () => FilePicker.saveFile(fileName: suggestedName, bytes: bytes),
    );
  }

  @override
  Future<Uint8List?> pickOne() async {
    try {
      final result = await FilePicker.pickFiles(withData: true);
      return result?.files.single.bytes;
    } finally {
      // Android copies picked files into the app cache; remove that copy.
      await FilePicker.clearTemporaryFiles();
    }
  }
}

/// Runs the save dialog [pick], then (when the platform stages exports in
/// Documents) removes FlowSafe's own staged copy.
///
/// Cleanup runs whether the dialog saved, was cancelled or failed. Only
/// the copy of this export counts: an older leftover is retried at the
/// next launch and never blamed on this one. If cleanup or the check
/// itself fails, the copy is assumed to be left. A readable (CSV or JSON)
/// copy left behind is always reported with [ExportCopyLeftException],
/// even when the dialog failed; an encrypted copy (.flowsafe or .recovery)
/// is retried.
@visibleForTesting
Future<bool> saveWithStaging({
  required String suggestedName,
  required bool stagesInDocuments,
  required Future<Directory> Function() documents,
  required Future<String?> Function() pick,
}) async {
  var saved = false;
  Object? failure;
  StackTrace? failureStack;
  try {
    saved = await pick() != null;
  } catch (e, st) {
    failure = e;
    failureStack = st;
  }
  var thisCopyLeft = false;
  if (stagesInDocuments) {
    try {
      final dir = await documents();
      await ExportStaging.cleanUp(dir);
      thisCopyLeft = await File(p.join(dir.path, suggestedName)).exists();
    } catch (_) {
      thisCopyLeft = true;
    }
  }
  if (thisCopyLeft && !_isEncryptedName(suggestedName)) {
    throw ExportCopyLeftException(saved: saved);
  }
  if (failure != null) Error.throwWithStackTrace(failure, failureStack!);
  return saved;
}

/// Password-protected files (backups and recovery copies), as opposed to
/// readable CSV and JSON exports.
bool _isEncryptedName(String name) =>
    name.endsWith('.flowsafe') || name.endsWith('.recovery');

/// The export dialog finished (or was cancelled), but FlowSafe couldn't
/// remove the readable copy it had to stage in its own Documents folder.
/// It is tried again at every launch.
class ExportCopyLeftException implements Exception {
  const ExportCopyLeftException({required this.saved});

  /// Whether the person's file was saved.
  final bool saved;
}

/// Copies of exports that a file dialog left in FlowSafe's own storage.
abstract final class ExportStaging {
  /// Names FlowSafe gives exports (see `BackupService.suggestedFileName`).
  static final _exportName = RegExp(
    r'^(FlowSafe-\d{4}-\d{2}-\d{2}\.(flowsafe|json|csv)'
    r'|FlowSafe-recovery-\d{4}-\d{2}-\d{2}\.recovery'
    r'|flowsafe-summary-\d{4}-\d{2}-\d{2}\.txt)$',
  );

  static bool isExportCopy(String fileName) => _exportName.hasMatch(fileName);

  /// Overwrites and deletes FlowSafe export copies directly in [dir]. Runs
  /// after every save, at launch and during "Delete all data". Only files
  /// with FlowSafe's own export names are touched, and links are skipped.
  ///
  /// Returns false if any copy could not be removed (it is tried again at
  /// the next launch). Never throws.
  static Future<bool> cleanUp(Directory dir) async {
    var allRemoved = true;
    try {
      if (!await dir.exists()) return true;
      await for (final e in dir.list(followLinks: false)) {
        if (e is! File || !isExportCopy(p.basename(e.path))) continue;
        try {
          await DatabaseEncryption.overwriteWithZeros(e);
          await e.delete();
        } on FileSystemException {
          allRemoved = false;
        }
      }
    } on FileSystemException {
      return false;
    }
    return allRemoved;
  }
}
