import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../data/local_db/database_location.dart';
import '../backup/backup_codec.dart';
import '../backup/password_feedback.dart';
import 'file_operation_lock.dart';

/// Where a file was found. The two `setAside` places are inside a folder an
/// earlier move created: its own files, and the ones that came from the old
/// folder.
enum RecoveryPlace { privateStorage, oldFolder, setAside, setAsideOldFolder }

/// One file FlowSafe found that belongs to its database or to an
/// interrupted update. Only the name and size are ever shown.
class RecoveryFile {
  const RecoveryFile({
    required this.place,
    required this.name,
    required this.bytes,
    this.folder,
  });

  final RecoveryPlace place;
  final String name;
  final int bytes;

  /// For the set-aside places: the name of the move's folder.
  final String? folder;
}

/// A set-aside folder whose marker or manifest can't be understood. Nothing
/// may open until it is looked at, because guessing could separate a
/// database from its write-ahead log.
class RecoveryStateException implements Exception {
  const RecoveryStateException();
}

/// The files are too large for one in-memory recovery copy.
class RecoveryTooLargeException implements Exception {
  const RecoveryTooLargeException();
}

/// Helps when FlowSafe stops at startup because database files conflict.
/// It never deletes, merges or opens any of them:
///
/// * [list] shows what is there (names and sizes only);
/// * [createArchive] makes one password-encrypted copy of every file, as
///   found, including files an interrupted move already set aside;
/// * [setAside] moves every file, unchanged, into a private folder so
///   FlowSafe can start with empty records.
///
/// Moving is driven by a manifest written before the first file moves. If
/// the app stops half-way, [finishInterrupted] completes the move at the
/// next launch before anything else opens, so a main database is never
/// opened without the side files that belong to it.
///
/// The files may be encrypted with this phone's key and are not decrypted
/// here, so a recovery copy is for keeping and for help, not for importing.
/// It is encrypted with the person's password because leftovers from an
/// interrupted encryption can hold plaintext records.
class RecoveryService {
  RecoveryService({
    required this.dataDirectory,
    required this.legacyDirectory,
    BackupCodec? codec,
    this.afterEachMove,
  }) : _codec = codec ?? BackupCodec();

  final Future<Directory> Function() dataDirectory;
  final Future<Directory> Function() legacyDirectory;
  final BackupCodec _codec;

  /// Test hook, called after every completed move with the running count.
  /// Throwing from it simulates the app stopping at that point.
  final void Function(int movedSoFar)? afterEachMove;

  static const archiveFormat = 'flowsafe-recovery';
  static const setAsidePrefix = 'set-aside-';
  static const manifestFormat = 'flowsafe-set-aside';
  static const inProgressName = '.in-progress';
  static const completedName = '.completed';
  static const _oldFolderName = 'old-folder';

  /// Largest total size copied into one archive. The archive is built in
  /// memory (base64 plus encryption), so this keeps it well within what a
  /// phone can hold.
  static const maxArchiveBytes = 48 * 1024 * 1024;

  /// Files that belong to the database or an interrupted update of it.
  static bool isRecoveryCandidate(String name) =>
      isOwnDatabaseFile(name) ||
      name == '$dbFileName.relocating' ||
      name == '$dbFileName.relocating.tmp';

  Future<List<RecoveryFile>> list() async {
    final found = <RecoveryFile>[];
    for (final (place, dir) in await _inventoryDirectories()) {
      for (final f in await _candidates(dir)) {
        found.add(
          RecoveryFile(
            place: place,
            name: p.basename(f.path),
            bytes: await f.length(),
            folder: _folderOf(place, dir),
          ),
        );
      }
    }
    return found;
  }

  /// A password-encrypted archive holding every file found, unchanged.
  /// Throws [ArgumentError] for a password the app wouldn't accept for a
  /// backup, [StateError] if there is nothing to copy and
  /// [RecoveryTooLargeException] if it would be too large.
  Future<Uint8List> createArchive(String password) =>
      FileOperationLock.run(() => _createArchive(password));

  Future<Uint8List> _createArchive(String password) async {
    if (!PasswordFeedback.check(password).acceptable) {
      throw ArgumentError('password too weak');
    }
    final sources = <(RecoveryPlace, String?, File)>[];
    var total = 0;
    for (final (place, dir) in await _inventoryDirectories()) {
      for (final f in await _candidates(dir)) {
        total += await f.length();
        sources.add((place, _folderOf(place, dir), f));
      }
    }
    if (sources.isEmpty) throw StateError('nothing to copy');
    if (total > maxArchiveBytes) throw const RecoveryTooLargeException();

    final files = <Map<String, Object>>[];
    for (final (place, folder, f) in sources) {
      files.add({
        'where': place.name,
        'folder': ?folder,
        'name': p.basename(f.path),
        'data': base64.encode(await f.readAsBytes()),
      });
    }
    final payload = utf8.encode(
      jsonEncode({
        'format': archiveFormat,
        'version': 1,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'files': files,
      }),
    );
    return _codec.encryptWithPassword(payload, password);
  }

  /// Moves every candidate file, unchanged, into a new folder
  /// `<data>/set-aside-<time>-<id>/` (files from the old folder go into its
  /// `old-folder` subfolder). Returns how many files moved.
  ///
  /// An interrupted earlier move is finished first. If a set-aside folder
  /// can't be understood, [RecoveryStateException] is thrown and nothing
  /// moves.
  Future<int> setAside() => FileOperationLock.run(_setAside);

  Future<int> _setAside() async {
    final data = await dataDirectory();
    await data.create(recursive: true);

    var moved = await _finishInterrupted();

    final pending = <_Entry>[];
    for (final (place, dir) in await _places()) {
      for (final f in await _candidates(dir)) {
        pending.add(_Entry(place, p.basename(f.path)));
      }
    }
    if (pending.isEmpty) return moved;

    final folder = await _newFolder(data);
    // Main files last. The manifest, not the order, is what keeps an
    // interruption safe, but this also keeps a bare main file out of view.
    pending.sort((a, b) => _weight(a.name).compareTo(_weight(b.name)));
    final manifest = jsonEncode({
      'format': manifestFormat,
      'version': 1,
      'id': p.basename(folder.path),
      'files': [
        for (final e in pending) {'place': e.place.name, 'name': e.name},
      ],
    });
    final tmp = File(p.join(folder.path, '$inProgressName.tmp'));
    await tmp.writeAsString(manifest, flush: true);
    await tmp.rename(p.join(folder.path, inProgressName));

    moved += await _runManifest(folder, pending, startAt: moved);
    return moved;
  }

  /// Completes a move that was interrupted. Safe to call at every launch:
  /// it does nothing when no set-aside folder is waiting. Returns how many
  /// files it moved.
  ///
  /// Throws [RecoveryStateException] if what is waiting can't be proved safe
  /// to finish (an unreadable or incomplete manifest, more than one waiting
  /// move, a file in two places) and lets file-system errors through; in
  /// both cases the caller must not open the database.
  ///
  /// Set [holdingLock] only when the caller already holds
  /// [FileOperationLock].
  Future<int> finishInterrupted({bool holdingLock = false}) => holdingLock
      ? _finishInterrupted()
      : FileOperationLock.run(_finishInterrupted);

  Future<int> _finishInterrupted() async {
    final data = await dataDirectory();
    if (!await data.exists()) return 0;
    final waiting = <Directory>[];
    await for (final e in data.list(followLinks: false)) {
      if (e is! Directory || !p.basename(e.path).startsWith(setAsidePrefix)) {
        continue;
      }
      // A folder with no marker is a finished one, or something FlowSafe
      // never started. Either way it is left exactly as it is.
      if (await File(p.join(e.path, inProgressName)).exists()) waiting.add(e);
    }
    if (waiting.isEmpty) return 0;
    // FlowSafe only ever has one move under way. Two would mean the files
    // may belong to either, so nothing is guessed.
    if (waiting.length > 1) throw const RecoveryStateException();
    final folder = waiting.single;
    final entries = await _readManifest(
      File(p.join(folder.path, inProgressName)),
      p.basename(folder.path),
    );
    return _runManifest(folder, entries, startAt: 0);
  }

  File _source(Map<RecoveryPlace, Directory> places, _Entry entry) =>
      File(p.join(places[entry.place]!.path, entry.name));

  File _destination(Directory folder, _Entry entry) => File(
    p.join(
      entry.place == RecoveryPlace.oldFolder
          ? p.join(folder.path, _oldFolderName)
          : folder.path,
      entry.name,
    ),
  );

  static Future<bool> _isPlainFile(File f) async =>
      await FileSystemEntity.type(f.path, followLinks: false) ==
      FileSystemEntityType.file;

  /// Proves that replaying [entries] is safe before anything moves. A
  /// replay that separated a database from its write-ahead log could lose
  /// committed records, so anything that does not fit exactly is refused.
  Future<void> _validate(Directory folder, List<_Entry> entries) async {
    if (entries.isEmpty) throw const RecoveryStateException();
    if (await File(p.join(folder.path, completedName)).exists()) {
      throw const RecoveryStateException();
    }
    final places = {for (final (place, dir) in await _places()) place: dir};
    final seen = <String>{};
    for (final entry in entries) {
      if (!places.containsKey(entry.place) ||
          !seen.add('${entry.place.name}/${entry.name}')) {
        throw const RecoveryStateException();
      }
      final source = _source(places, entry);
      final destination = _destination(folder, entry);
      final inPlace = await _isPlainFile(source);
      final moved = await _isPlainFile(destination);
      // Exactly one copy: not yet moved, or already moved. Neither means
      // the manifest names something that never was; both means two
      // different files want the same name. Neither is guessed at.
      if (inPlace == moved) throw const RecoveryStateException();
    }
    // The manifest must have been a full inventory. A database file still
    // sitting in a place the manifest covers, but not named in it, would be
    // left behind and then opened without (or with the wrong) side files.
    // Every place is checked, whether or not the manifest mentions it: a
    // manifest that covers only the old folder must not leave a main
    // database behind in private storage.
    for (final MapEntry(key: place, value: dir) in places.entries) {
      for (final f in await _candidates(dir)) {
        if (!seen.contains('${place.name}/${p.basename(f.path)}')) {
          throw const RecoveryStateException();
        }
      }
    }
    // Nothing unexpected may already sit in the move's own folder either.
    final nested = Directory(p.join(folder.path, _oldFolderName));
    final nestedType = await FileSystemEntity.type(
      nested.path,
      followLinks: false,
    );
    if (nestedType != FileSystemEntityType.notFound &&
        nestedType != FileSystemEntityType.directory) {
      throw const RecoveryStateException();
    }
    final present = <String>{
      for (final f in await _candidates(folder)) 'in/${p.basename(f.path)}',
      for (final f in await _candidates(nested)) 'old/${p.basename(f.path)}',
    };
    final expected = {
      for (final e in entries)
        '${e.place == RecoveryPlace.oldFolder ? 'old' : 'in'}/${e.name}',
    };
    if (!expected.containsAll(present)) throw const RecoveryStateException();
  }

  Future<int> _runManifest(
    Directory folder,
    List<_Entry> entries, {
    required int startAt,
  }) async {
    await _validate(folder, entries);
    final places = {for (final (place, dir) in await _places()) place: dir};
    var moved = 0;
    for (final entry in entries) {
      final source = _source(places, entry);
      final destination = _destination(folder, entry);
      if (!await _isPlainFile(source)) continue; // moved by an earlier run
      await destination.parent.create(recursive: true);
      // `rename` would silently replace a file that appeared since the
      // check above; never lose one.
      if (await FileSystemEntity.type(destination.path, followLinks: false) !=
          FileSystemEntityType.notFound) {
        throw const RecoveryStateException();
      }
      await source.rename(destination.path);
      moved++;
      afterEachMove?.call(startAt + moved);
    }
    final done = p.join(folder.path, completedName);
    if (await FileSystemEntity.type(done, followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw const RecoveryStateException();
    }
    await File(p.join(folder.path, inProgressName)).rename(done);
    return moved;
  }

  Future<List<_Entry>> _readManifest(File marker, String folderName) async {
    try {
      final json = jsonDecode(await marker.readAsString());
      if (json is! Map ||
          json['format'] != manifestFormat ||
          json['version'] != 1 ||
          json['id'] != folderName ||
          json['files'] is! List) {
        throw const RecoveryStateException();
      }
      return [
        for (final f in json['files'] as List)
          _Entry(
            RecoveryPlace.values.byName((f as Map)['place'] as String),
            _safeName(f['name'] as String),
          ),
      ];
    } on RecoveryStateException {
      rethrow;
    } catch (_) {
      throw const RecoveryStateException();
    }
  }

  /// A manifest may only name plain file names that are FlowSafe's own.
  static String _safeName(String name) {
    if (name != p.basename(name) || !isRecoveryCandidate(name)) {
      throw const RecoveryStateException();
    }
    return name;
  }

  static int _weight(String name) {
    if (name == dbFileName) return 3;
    if (name.endsWith('-wal') ||
        name.endsWith('-shm') ||
        name.endsWith('-journal')) {
      return 0;
    }
    return 1;
  }

  Future<List<(RecoveryPlace, Directory)>> _places() async {
    final data = await dataDirectory();
    final old = await legacyDirectory();
    return [
      (RecoveryPlace.privateStorage, data),
      if (!p.equals(data.path, old.path)) (RecoveryPlace.oldFolder, old),
    ];
  }

  /// The two normal places plus any folder an interrupted move is still
  /// working on, so an archive made after a partial move misses nothing.
  Future<List<(RecoveryPlace, Directory)>> _inventoryDirectories() async {
    final dirs = await _places();
    final data = await dataDirectory();
    if (await data.exists()) {
      await for (final e in data.list(followLinks: false)) {
        if (e is Directory &&
            p.basename(e.path).startsWith(setAsidePrefix) &&
            await File(p.join(e.path, inProgressName)).exists()) {
          dirs.add((RecoveryPlace.setAside, e));
          final nested = Directory(p.join(e.path, _oldFolderName));
          if (await nested.exists()) {
            dirs.add((RecoveryPlace.setAsideOldFolder, nested));
          }
        }
      }
    }
    return dirs;
  }

  /// The move folder's name for a set-aside place.
  static String? _folderOf(RecoveryPlace place, Directory dir) =>
      switch (place) {
        RecoveryPlace.setAside => p.basename(dir.path),
        RecoveryPlace.setAsideOldFolder => p.basename(dir.parent.path),
        _ => null,
      };

  Future<List<File>> _candidates(Directory dir) async {
    if (!await dir.exists()) return const [];
    final files = <File>[];
    await for (final e in dir.list(followLinks: false)) {
      if (!isRecoveryCandidate(p.basename(e.path))) continue;
      // A link or folder wearing a database file's name is not guessed at.
      if (e is! File) throw const RecoveryStateException();
      files.add(e);
    }
    files.sort((a, b) => a.path.compareTo(b.path));
    return files;
  }

  /// A folder that did not exist before. `createTemp` creates it
  /// exclusively, so nothing already there is ever reused.
  static Future<Directory> _newFolder(Directory data) => data.createTemp(
    '$setAsidePrefix${DateTime.now().millisecondsSinceEpoch}-',
  );
}

class _Entry {
  const _Entry(this.place, this.name);
  final RecoveryPlace place;
  final String name;
}
