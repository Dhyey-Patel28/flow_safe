import 'dart:convert';
import 'dart:io';

import 'package:flow_safe/data/local_db/database_location.dart';
import 'package:flow_safe/services/backup/backup_codec.dart';
import 'package:flow_safe/services/recovery/file_operation_lock.dart';
import 'package:flow_safe/services/recovery/recovery_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _fastKdf = KdfParams(memoryKiB: 8192, passes: 1, lanes: 1);
const _password = 'correct horse battery staple';

void main() {
  late Directory root;
  late Directory data;
  late Directory old;

  File inDir(Directory d, String name) => File(p.join(d.path, name));

  RecoveryService make({void Function(int)? afterEachMove}) => RecoveryService(
    dataDirectory: () async => data,
    legacyDirectory: () async => old,
    codec: const BackupCodec(kdfParams: _fastKdf),
    afterEachMove: afterEachMove,
  );

  late RecoveryService service;

  setUp(() {
    root = Directory.systemTemp.createTempSync('flowsafe_recovery');
    data = Directory(p.join(root.path, 'data'))..createSync();
    old = Directory(p.join(root.path, 'docs'))..createSync();
    service = make();
  });
  tearDown(() => root.deleteSync(recursive: true));

  /// A main database with its WAL in private storage, a stray sidecar and a
  /// leftover conversion file in the old folder.
  void conflict() {
    inDir(data, dbFileName).writeAsStringSync('main');
    inDir(data, '$dbFileName-wal').writeAsStringSync('committed-in-wal');
    inDir(data, '$dbFileName.encrypting').writeAsStringSync('conversion');
    inDir(old, '$dbFileName-wal').writeAsStringSync('stray-wal');
    // Not FlowSafe database files:
    inDir(old, 'notes.txt').writeAsStringSync('mine');
    inDir(data, '.delete-pending').writeAsStringSync('marker');
    inDir(old, '$dbFileName.relocating-notes').writeAsStringSync('mine too');
    Directory(p.join(data.path, 'recovery')).createSync();
    inDir(
      Directory(p.join(data.path, 'recovery')),
      'undo.bin',
    ).writeAsStringSync('undo');
  }

  /// Writes a manifest the way the service does, for crafting odd states.
  void writeManifest(
    Directory folder,
    List<(String, String)> files, {
    String? id,
    String marker = RecoveryService.inProgressName,
  }) {
    inDir(folder, marker).writeAsStringSync(
      jsonEncode({
        'format': RecoveryService.manifestFormat,
        'version': 1,
        'id': id ?? p.basename(folder.path),
        'files': [
          for (final (place, name) in files) {'place': place, 'name': name},
        ],
      }),
    );
  }

  Directory pendingFolder([String name = 'set-aside-9-aaaaaaaa']) =>
      Directory(p.join(data.path, name))..createSync();

  /// Windows needs a privilege to create links; without it these checks
  /// can't be exercised there (they run on macOS and Linux).
  bool tryLink(String at, String to) {
    try {
      Link(at).createSync(to);
      return true;
    } on FileSystemException {
      markTestSkipped('this system does not allow creating links');
      return false;
    }
  }

  List<Directory> folders() => data
      .listSync()
      .whereType<Directory>()
      .where((d) => p.basename(d.path).startsWith('set-aside-'))
      .toList();

  bool anyCandidateLeft() => [data, old].any(
    (d) => d.listSync().whereType<File>().any(
      (f) => RecoveryService.isRecoveryCandidate(p.basename(f.path)),
    ),
  );

  group('inventory', () {
    test('lists only exact database files, with names and sizes', () async {
      conflict();
      final files = await service.list();
      expect(files.map((f) => '${f.place.name}:${f.name}').toSet(), {
        'privateStorage:$dbFileName',
        'privateStorage:$dbFileName-wal',
        'privateStorage:$dbFileName.encrypting',
        'oldFolder:$dbFileName-wal',
      });
      expect(
        files.firstWhere((f) => f.place == RecoveryPlace.oldFolder).bytes,
        9,
      );
    });

    test('only the exact marker names count, not lookalikes', () {
      expect(
        RecoveryService.isRecoveryCandidate('$dbFileName.relocating'),
        isTrue,
      );
      expect(
        RecoveryService.isRecoveryCandidate('$dbFileName.relocating.tmp'),
        isTrue,
      );
      expect(
        RecoveryService.isRecoveryCandidate('$dbFileName.relocating-notes'),
        isFalse,
      );
    });
  });

  group('recovery copy', () {
    test('needs the password and holds every file unchanged', () async {
      conflict();
      final bytes = await service.createArchive(_password);
      expect(
        utf8.decode(bytes, allowMalformed: true),
        isNot(contains('stray-wal')),
      );
      const codec = BackupCodec(kdfParams: _fastKdf);
      await expectLater(
        codec.decryptWithPassword(bytes, 'wrong password here'),
        throwsA(isA<BackupException>()),
      );
      final json =
          jsonDecode(
                utf8.decode(await codec.decryptWithPassword(bytes, _password)),
              )
              as Map<String, dynamic>;
      expect(json['format'], RecoveryService.archiveFormat);
      final files = {
        for (final f in json['files'] as List)
          '${f['where']}:${f['name']}': utf8.decode(
            base64.decode(f['data'] as String),
          ),
      };
      expect(files['oldFolder:$dbFileName-wal'], 'stray-wal');
      expect(files['privateStorage:$dbFileName-wal'], 'committed-in-wal');
      expect(files['privateStorage:$dbFileName'], 'main');
      expect(files.length, 4);
      // Making a copy changes nothing on disk.
      expect(inDir(old, '$dbFileName-wal').existsSync(), isTrue);
    });

    test('weak or empty passwords are refused by the service itself', () async {
      conflict();
      for (final weak in ['', 'short', 'password1234']) {
        await expectLater(
          service.createArchive(weak),
          throwsArgumentError,
          reason: 'password "$weak"',
        );
      }
    });

    test('an archive of nothing is refused', () async {
      await expectLater(service.createArchive(_password), throwsStateError);
    });

    test('files too large for one in-memory archive are refused', () async {
      final big = inDir(data, dbFileName).openSync(mode: FileMode.write);
      big.truncateSync(RecoveryService.maxArchiveBytes + 1); // sparse
      big.closeSync();
      await expectLater(
        service.createArchive(_password),
        throwsA(isA<RecoveryTooLargeException>()),
      );
    });
  });

  group('setting aside', () {
    test('moves every file unchanged and nothing else', () async {
      conflict();
      expect(await service.setAside(), 4);

      expect(anyCandidateLeft(), isFalse);
      // Unrelated files stay where they were.
      expect(inDir(old, 'notes.txt').readAsStringSync(), 'mine');
      expect(inDir(old, '$dbFileName.relocating-notes').existsSync(), isTrue);
      expect(inDir(data, '.delete-pending').readAsStringSync(), 'marker');
      expect(
        File(p.join(data.path, 'recovery', 'undo.bin')).readAsStringSync(),
        'undo',
      );

      final folder = folders().single;
      // A database family stays together, under its original names.
      expect(inDir(folder, dbFileName).readAsStringSync(), 'main');
      expect(
        inDir(folder, '$dbFileName-wal').readAsStringSync(),
        'committed-in-wal',
      );
      expect(
        File(
          p.join(folder.path, 'old-folder', '$dbFileName-wal'),
        ).readAsStringSync(),
        'stray-wal',
      );
      expect(
        inDir(folder, RecoveryService.inProgressName).existsSync(),
        isFalse,
      );
      expect(inDir(folder, RecoveryService.completedName).existsSync(), isTrue);
      expect(await service.list(), isEmpty);
      expect(await service.setAside(), 0);
    });

    test('nothing to move creates no folder', () async {
      expect(await service.setAside(), 0);
      expect(data.listSync(), isEmpty);
    });

    test('every run uses a brand-new folder', () async {
      inDir(data, '$dbFileName-wal').writeAsStringSync('one');
      await service.setAside();
      inDir(data, '$dbFileName-wal').writeAsStringSync('two');
      await service.setAside();
      final names = folders().map((d) => p.basename(d.path)).toSet();
      expect(names, hasLength(2));
    });

    test('a populated folder FlowSafe did not start is never reused or '
        'touched', () async {
      final foreign = Directory(p.join(data.path, 'set-aside-1-aaaaaaaa'))
        ..createSync();
      inDir(foreign, '$dbFileName-wal').writeAsStringSync('someone else');
      inDir(data, '$dbFileName-wal').writeAsStringSync('mine');

      await service.setAside();
      expect(
        inDir(foreign, '$dbFileName-wal').readAsStringSync(),
        'someone else',
      );
      expect(inDir(foreign, 'flow_safe.sqlite').existsSync(), isFalse);
      expect(folders(), hasLength(2));
    });
  });

  group('an interrupted move', () {
    test('stopping after any single move is finished by the next start, '
        'always in the same folder', () async {
      conflict();
      final total = (await service.list()).length;
      expect(total, 4);
      for (var stopAfter = 1; stopAfter < total; stopAfter++) {
        // Fresh files for every round.
        for (final d in folders()) {
          d.deleteSync(recursive: true);
        }
        for (final f in [
          data,
          old,
        ].expand((d) => d.listSync().whereType<File>())) {
          if (RecoveryService.isRecoveryCandidate(p.basename(f.path))) {
            f.deleteSync();
          }
        }
        conflict();

        final interrupted = make(
          afterEachMove: (n) {
            if (n == stopAfter) throw const FileSystemException('stopped');
          },
        );
        await expectLater(
          interrupted.setAside(),
          throwsA(isA<FileSystemException>()),
          reason: 'stop after $stopAfter',
        );
        final folder = folders().single;
        // The marker says the move is not finished.
        expect(
          inDir(folder, RecoveryService.inProgressName).existsSync(),
          isTrue,
          reason: 'stop after $stopAfter',
        );

        // The next launch finishes it before anything opens.
        await make().finishInterrupted();
        expect(anyCandidateLeft(), isFalse, reason: 'stop after $stopAfter');
        expect(folders(), hasLength(1));
        expect(inDir(folder, dbFileName).readAsStringSync(), 'main');
        expect(
          inDir(folder, '$dbFileName-wal').readAsStringSync(),
          'committed-in-wal',
        );
        expect(
          inDir(folder, RecoveryService.inProgressName).existsSync(),
          isFalse,
        );
        // Doing it again changes nothing.
        expect(await make().finishInterrupted(), 0);
      }
    });

    test('stopping after the last move but before the marker is cleared '
        'is finished safely', () async {
      conflict();
      final folderBefore = folders().length;
      final interrupted = make(
        afterEachMove: (n) {
          if (n == 4) throw const FileSystemException('stopped');
        },
      );
      await expectLater(
        interrupted.setAside(),
        throwsA(isA<FileSystemException>()),
      );
      expect(folderBefore, 0);
      // A later database does not land in that folder; the marker is
      // cleared first and the new run gets its own folder.
      await make().finishInterrupted();
      inDir(data, dbFileName).writeAsStringSync('later');
      await make().setAside();
      expect(folders(), hasLength(2));
    });

    test('an archive made after a partial move still has every file', () async {
      conflict();
      final interrupted = make(
        afterEachMove: (n) {
          if (n == 2) throw const FileSystemException('stopped');
        },
      );
      await expectLater(
        interrupted.setAside(),
        throwsA(isA<FileSystemException>()),
      );
      final listed = await service.list();
      expect(listed, hasLength(4));
      expect(listed.any((f) => f.place == RecoveryPlace.setAside), isTrue);

      final bytes = await service.createArchive(_password);
      final json =
          jsonDecode(
                utf8.decode(
                  await const BackupCodec(
                    kdfParams: _fastKdf,
                  ).decryptWithPassword(bytes, _password),
                ),
              )
              as Map<String, dynamic>;
      final contents = {
        for (final f in json['files'] as List)
          utf8.decode(base64.decode(f['data'] as String)),
      };
      expect(contents, {'main', 'committed-in-wal', 'conversion', 'stray-wal'});
    });

    test('a marker that cannot be understood blocks everything', () async {
      conflict();
      final folder = Directory(p.join(data.path, 'set-aside-9-bbbbbbbb'))
        ..createSync();
      for (final bad in [
        'x',
        '',
        '{"format":"other"}',
        '{"format":"flowsafe-set-aside","version":2,"files":[]}',
      ]) {
        inDir(folder, RecoveryService.inProgressName).writeAsStringSync(bad);
        await expectLater(
          make().finishInterrupted(),
          throwsA(isA<RecoveryStateException>()),
          reason: 'marker "$bad"',
        );
        await expectLater(
          service.setAside(),
          throwsA(isA<RecoveryStateException>()),
          reason: 'marker "$bad"',
        );
      }
      // Nothing was moved or deleted.
      expect(inDir(data, dbFileName).readAsStringSync(), 'main');
      expect(inDir(old, '$dbFileName-wal').readAsStringSync(), 'stray-wal');
    });

    test(
      'a manifest can only name FlowSafe database files, never paths',
      () async {
        final outside = File(p.join(root.path, 'precious.txt'))
          ..writeAsStringSync('keep');
        final folder = Directory(p.join(data.path, 'set-aside-9-cccccccc'))
          ..createSync();
        for (final name in ['../precious.txt', 'notes.txt', '../../x']) {
          inDir(folder, RecoveryService.inProgressName).writeAsStringSync(
            jsonEncode({
              'format': RecoveryService.manifestFormat,
              'version': 1,
              'id': p.basename(folder.path),
              'files': [
                {'place': 'oldFolder', 'name': name},
              ],
            }),
          );
          await expectLater(
            make().finishInterrupted(),
            throwsA(isA<RecoveryStateException>()),
            reason: 'name $name',
          );
        }
        expect(outside.readAsStringSync(), 'keep');
      },
    );

    test('a file that already exists at its destination is refused, never '
        'renamed beside it or overwritten', () async {
      final folder = Directory(p.join(data.path, 'set-aside-9-dddddddd'))
        ..createSync();
      inDir(folder, '$dbFileName-wal').writeAsStringSync('already-here');
      inDir(data, '$dbFileName-wal').writeAsStringSync('still-in-place');
      writeManifest(folder, [('privateStorage', '$dbFileName-wal')]);

      await expectLater(
        make().finishInterrupted(),
        throwsA(isA<RecoveryStateException>()),
      );
      expect(
        inDir(folder, '$dbFileName-wal').readAsStringSync(),
        'already-here',
      );
      expect(
        inDir(data, '$dbFileName-wal').readAsStringSync(),
        'still-in-place',
      );
      expect(folder.listSync().whereType<File>().length, 2); // wal + marker
    });

    test('a finished folder is left exactly as it is', () async {
      final done = Directory(p.join(data.path, 'set-aside-1-eeeeeeee'))
        ..createSync();
      inDir(done, RecoveryService.completedName).writeAsStringSync('x');
      inDir(done, dbFileName).writeAsStringSync('kept');
      expect(await make().finishInterrupted(), 0);
      expect(inDir(done, dbFileName).readAsStringSync(), 'kept');
    });
  });
  group('a manifest must prove the replay is safe', () {
    void expectRefused(String why) {
      expect(
        make().finishInterrupted(),
        throwsA(isA<RecoveryStateException>()),
        reason: why,
      );
    }

    test('a manifest naming only the WAL while a main database is also '
        'there is refused, and nothing moves', () async {
      inDir(data, dbFileName).writeAsStringSync('main');
      inDir(data, '$dbFileName-wal').writeAsStringSync('wal');
      writeManifest(pendingFolder(), [('privateStorage', '$dbFileName-wal')]);
      expectRefused('incomplete inventory');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(inDir(data, '$dbFileName-wal').existsSync(), isTrue);
      expect(inDir(data, dbFileName).existsSync(), isTrue);
    });

    test('empty and duplicate manifests are refused', () async {
      inDir(data, '$dbFileName-wal').writeAsStringSync('wal');
      final f = pendingFolder();
      writeManifest(f, const []);
      expectRefused('empty');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      writeManifest(f, [
        ('privateStorage', '$dbFileName-wal'),
        ('privateStorage', '$dbFileName-wal'),
      ]);
      expectRefused('duplicate');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(inDir(data, '$dbFileName-wal').existsSync(), isTrue);
    });

    test('a place that is not a source is refused', () async {
      inDir(data, '$dbFileName-wal').writeAsStringSync('wal');
      writeManifest(pendingFolder(), [('setAside', '$dbFileName-wal')]);
      expectRefused('setAside as source');
    });

    test('a manifest that belongs to another folder is refused', () async {
      inDir(data, '$dbFileName-wal').writeAsStringSync('wal');
      writeManifest(pendingFolder(), [
        ('privateStorage', '$dbFileName-wal'),
      ], id: 'set-aside-1-zzzzzzzz');
      expectRefused('wrong id');
    });

    test('a name missing from both its place and its destination is '
        'refused', () async {
      inDir(data, dbFileName).writeAsStringSync('main');
      writeManifest(pendingFolder(), [
        ('privateStorage', '$dbFileName-wal'), // never existed anywhere
        ('privateStorage', dbFileName),
      ]);
      expectRefused('missing both');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(inDir(data, dbFileName).existsSync(), isTrue);
    });

    test('two waiting moves are refused', () async {
      inDir(data, '$dbFileName-wal').writeAsStringSync('wal');
      writeManifest(pendingFolder('set-aside-1-aaaaaaaa'), [
        ('privateStorage', '$dbFileName-wal'),
      ]);
      writeManifest(pendingFolder('set-aside-2-bbbbbbbb'), [
        ('privateStorage', '$dbFileName-wal'),
      ]);
      expectRefused('two pending');
    });

    test('a folder with both markers is refused', () async {
      inDir(data, '$dbFileName-wal').writeAsStringSync('wal');
      final f = pendingFolder();
      writeManifest(f, [('privateStorage', '$dbFileName-wal')]);
      inDir(f, RecoveryService.completedName).writeAsStringSync('x');
      expectRefused('both markers');
    });

    test('a manifest that covers only one place must not leave a database '
        'behind in the other', () async {
      // WAL with records in the old folder, main database in private storage.
      inDir(data, dbFileName).writeAsStringSync('main');
      inDir(old, '$dbFileName-wal').writeAsStringSync('records');
      writeManifest(pendingFolder(), [('oldFolder', '$dbFileName-wal')]);
      expectRefused('private main not in manifest');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(inDir(old, '$dbFileName-wal').existsSync(), isTrue);
    });

    test('the reverse: manifest covers private storage only', () async {
      inDir(data, '$dbFileName-wal').writeAsStringSync('records');
      inDir(old, dbFileName).writeAsStringSync('main');
      writeManifest(pendingFolder(), [('privateStorage', '$dbFileName-wal')]);
      expectRefused('old-folder main not in manifest');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(inDir(data, '$dbFileName-wal').existsSync(), isTrue);
    });

    test('an unexpected database file already in the move folder is '
        'refused', () async {
      inDir(data, '$dbFileName-wal').writeAsStringSync('wal');
      final f = pendingFolder();
      inDir(f, dbFileName).writeAsStringSync('stray');
      writeManifest(f, [('privateStorage', '$dbFileName-wal')]);
      expectRefused('stray file in destination');
    });

    test(
      'a link wearing a database file name is refused, not ignored',
      () async {
        final target = File(p.join(root.path, 'elsewhere'))
          ..writeAsStringSync('x');
        if (!tryLink(p.join(data.path, '$dbFileName-wal'), target.path)) return;
        await expectLater(
          service.setAside(),
          throwsA(isA<RecoveryStateException>()),
        );
        expect(target.readAsStringSync(), 'x');
      },
    );

    test('a linked old-folder inside the move folder is refused', () async {
      inDir(data, '$dbFileName-wal').writeAsStringSync('wal');
      final f = pendingFolder();
      final outside = Directory(p.join(root.path, 'outside'))..createSync();
      if (!tryLink(p.join(f.path, 'old-folder'), outside.path)) return;
      writeManifest(f, [('privateStorage', '$dbFileName-wal')]);
      expectRefused('linked old-folder');
    });

    test('startup order: a complete manifest still finishes', () async {
      conflict();
      final f = pendingFolder();
      writeManifest(f, [
        ('privateStorage', '$dbFileName-wal'),
        ('privateStorage', '$dbFileName.encrypting'),
        ('oldFolder', '$dbFileName-wal'),
        ('privateStorage', dbFileName),
      ]);
      expect(await make().finishInterrupted(), 4);
      expect(anyCandidateLeft(), isFalse);
    });
  });

  group('recovery copies and the operation gate', () {
    test('archive entries keep their original location', () async {
      conflict();
      final interrupted = make(
        afterEachMove: (n) {
          if (n == 2) throw const FileSystemException('stopped');
        },
      );
      await expectLater(
        interrupted.setAside(),
        throwsA(isA<FileSystemException>()),
      );
      final listed = await service.list();
      expect(
        listed.where((f) => f.place == RecoveryPlace.setAsideOldFolder),
        isNotEmpty,
        reason: 'the old folder file keeps its own place',
      );
      final json =
          jsonDecode(
                utf8.decode(
                  await const BackupCodec(
                    kdfParams: _fastKdf,
                  ).decryptWithPassword(
                    await service.createArchive(_password),
                    _password,
                  ),
                ),
              )
              as Map<String, dynamic>;
      final keys = [
        for (final f in json['files'] as List)
          '${f['where']}/${f['folder'] ?? '-'}/${f['name']}',
      ];
      expect(keys.toSet().length, keys.length, reason: 'all distinguishable');
    });

    test('operations on files run one at a time', () async {
      conflict();
      final events = <String>[];
      final first = make(
        afterEachMove: (n) => events.add('a$n'),
      ).setAside().then((_) => events.add('a-done'));
      final second = make(
        afterEachMove: (n) => events.add('b$n'),
      ).setAside().then((_) => events.add('b-done'));
      await Future.wait([first, second]);
      // The first finishes completely before the second does anything.
      expect(events.indexOf('a-done'), lessThan(events.indexOf('b-done')));
      expect(events.where((e) => e.startsWith('b') && e != 'b-done'), isEmpty);
    });
  });

  group('the operation gate releases on failure', () {
    test('a failed operation does not block the next one', () async {
      conflict();
      final failing = make(
        afterEachMove: (n) => throw const FileSystemException('stopped'),
      );
      await expectLater(
        failing.setAside(),
        throwsA(isA<FileSystemException>()),
      );
      // The next operation runs and finishes the interrupted move.
      expect(await make().finishInterrupted(), greaterThan(0));
      expect(anyCandidateLeft(), isFalse);
    });

    test('a synchronous throw also releases it', () async {
      await expectLater(
        FileOperationLock.run<void>(() => throw StateError('boom')),
        throwsA(isA<StateError>()),
      );
      expect(await FileOperationLock.run(() async => 7), 7);
    });
  });
}
