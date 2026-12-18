import 'dart:io';

import 'package:flow_safe/data/local_db/database_location.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late Directory legacy;
  late Directory target;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('flowsafe_reloc_');
    legacy = Directory(p.join(root.path, 'Documents'))..createSync();
    target = Directory(p.join(root.path, 'Support', dataDirName));
  });

  tearDown(() async {
    await root.delete(recursive: true);
  });

  File inDir(Directory d, String name) => File(p.join(d.path, name));

  test('does nothing when there is no legacy database', () async {
    expect(
      await relocateLegacyDatabase(from: legacy, to: target),
      RelocationResult.nothingToMove,
    );
    expect(target.existsSync(), isFalse);
  });

  test('moves the database and every SQLite sidecar intact', () async {
    inDir(legacy, dbFileName).writeAsStringSync('main');
    inDir(legacy, '$dbFileName-journal').writeAsStringSync('journal');
    inDir(legacy, '$dbFileName-wal').writeAsStringSync('wal');

    expect(
      await relocateLegacyDatabase(from: legacy, to: target),
      RelocationResult.moved,
    );

    expect(inDir(target, dbFileName).readAsStringSync(), 'main');
    expect(inDir(target, '$dbFileName-journal').readAsStringSync(), 'journal');
    expect(inDir(target, '$dbFileName-wal').readAsStringSync(), 'wal');
    expect(legacy.listSync(), isEmpty);
  });

  test('never overwrites an existing database in the target', () async {
    inDir(legacy, dbFileName).writeAsStringSync('legacy');
    target.createSync(recursive: true);
    inDir(target, dbFileName).writeAsStringSync('current');

    expect(
      await relocateLegacyDatabase(from: legacy, to: target),
      RelocationResult.keptBoth,
    );
    expect(inDir(target, dbFileName).readAsStringSync(), 'current');
    expect(inDir(legacy, dbFileName).readAsStringSync(), 'legacy');
  });

  test('finishes a move that was interrupted after the sidecars', () async {
    // Simulates a crash after moving the journal but before the main file.
    inDir(legacy, dbFileName).writeAsStringSync('main');
    target.createSync(recursive: true);
    inDir(target, '$dbFileName-journal').writeAsStringSync('journal');

    expect(
      await relocateLegacyDatabase(from: legacy, to: target),
      RelocationResult.moved,
    );
    expect(inDir(target, dbFileName).readAsStringSync(), 'main');
    expect(inDir(target, '$dbFileName-journal').readAsStringSync(), 'journal');
  });

  test(
    'a failed move is rolled back so the WAL stays with its database',
    () async {
      inDir(legacy, dbFileName).writeAsStringSync('main');
      inDir(legacy, '$dbFileName-wal').writeAsStringSync('wal');
      // A folder where the main file should go makes its rename fail after
      // the WAL has already moved.
      Directory(p.join(target.path, dbFileName)).createSync(recursive: true);

      await expectLater(
        relocateLegacyDatabase(from: legacy, to: target),
        throwsA(isA<FileSystemException>()),
      );
      expect(inDir(legacy, dbFileName).readAsStringSync(), 'main');
      expect(inDir(legacy, '$dbFileName-wal').readAsStringSync(), 'wal');
      expect(inDir(target, '$dbFileName-wal').existsSync(), isFalse);
    },
  );

  test('only FlowSafe database names count as its own files', () {
    for (final name in [
      'flow_safe.sqlite',
      'flow_safe.sqlite-wal',
      'flow_safe.sqlite.encrypting-journal',
      'flow_safe.sqlite.plaintext-old',
      'flow_safe.sqlite.unreadable-1700000000000-shm',
    ]) {
      expect(isOwnDatabaseFile(name), isTrue, reason: name);
    }
    for (final name in [
      'flow_safe.sqlite.personal-copy',
      'flow_safe.sqlite-wal.bak',
      'my_flow_safe.sqlite',
    ]) {
      expect(isOwnDatabaseFile(name), isFalse, reason: name);
    }
  });

  test(
    'a WAL moved by an earlier launch is moved back if the retry fails',
    () async {
      target.createSync(recursive: true);
      inDir(legacy, dbFileName).writeAsStringSync('main');
      // An earlier launch moved the WAL, then died before the main file.
      inDir(target, '$dbFileName-wal').writeAsStringSync('committed');
      Directory(p.join(target.path, dbFileName)).createSync(recursive: true);

      await expectLater(
        relocateLegacyDatabase(from: legacy, to: target),
        throwsA(isA<FileSystemException>()),
      );
      expect(inDir(legacy, '$dbFileName-wal').readAsStringSync(), 'committed');
      expect(inDir(target, '$dbFileName-wal').existsSync(), isFalse);
    },
  );

  test('the same side file in both folders stops the move', () async {
    target.createSync(recursive: true);
    inDir(legacy, dbFileName).writeAsStringSync('main');
    inDir(legacy, '$dbFileName-wal').writeAsStringSync('one');
    inDir(target, '$dbFileName-wal').writeAsStringSync('two');

    await expectLater(
      relocateLegacyDatabase(from: legacy, to: target),
      throwsA(isA<RelocationIncompleteException>()),
    );
    expect(inDir(legacy, '$dbFileName-wal').readAsStringSync(), 'one');
    expect(inDir(target, '$dbFileName-wal').readAsStringSync(), 'two');
    expect(inDir(legacy, dbFileName).existsSync(), isTrue);
  });

  test('side files without their database are detected', () async {
    target.createSync(recursive: true);
    expect(await hasSidecarFiles(target), isFalse);
    inDir(target, '$dbFileName-wal').writeAsStringSync('wal');
    expect(await hasSidecarFiles(target), isTrue);
    inDir(target, dbFileName).writeAsStringSync('main');
    expect(await hasSidecarFiles(target), isFalse);
  });

  test('files from an interrupted encryption move with the database', () async {
    // Encryption renamed the original aside and died before putting the
    // encrypted copy in place: there is no main file at all.
    inDir(legacy, '$dbFileName.plaintext-old').writeAsStringSync('records');
    inDir(legacy, '$dbFileName.plaintext-old-wal').writeAsStringSync('wal');
    inDir(legacy, '$dbFileName.encrypting').writeAsStringSync('copy');

    expect(await hasDatabaseFiles(legacy), isTrue);
    expect(
      await relocateLegacyDatabase(from: legacy, to: target),
      RelocationResult.moved,
    );
    expect(
      inDir(target, '$dbFileName.plaintext-old').readAsStringSync(),
      'records',
    );
    expect(
      inDir(target, '$dbFileName.plaintext-old-wal').readAsStringSync(),
      'wal',
    );
    expect(inDir(target, '$dbFileName.encrypting').readAsStringSync(), 'copy');
    expect(await hasDatabaseFiles(legacy), isFalse);
  });

  test('a lone conversion file in the target stops the move', () async {
    target.createSync(recursive: true);
    inDir(legacy, dbFileName).writeAsStringSync('main');
    inDir(target, '$dbFileName.plaintext-old').writeAsStringSync('other');
    await expectLater(
      relocateLegacyDatabase(from: legacy, to: target),
      throwsA(isA<RelocationIncompleteException>()),
    );
    expect(inDir(legacy, dbFileName).readAsStringSync(), 'main');
    expect(
      inDir(target, '$dbFileName.plaintext-old').readAsStringSync(),
      'other',
    );
  });

  group('a move interrupted part-way through the family', () {
    test(
      'is finished on the next launch, not mistaken for two databases',
      () async {
        target.createSync(recursive: true);
        // The earlier launch wrote its marker, moved the encrypted copy and
        // died before moving the original.
        inDir(target, '$dbFileName.relocating').writeAsStringSync('x');
        inDir(target, '$dbFileName.encrypting').writeAsStringSync('copy');
        inDir(legacy, '$dbFileName.plaintext-old').writeAsStringSync('records');
        inDir(legacy, '$dbFileName.plaintext-old-wal').writeAsStringSync('wal');

        expect(
          await relocateLegacyDatabase(from: legacy, to: target),
          RelocationResult.moved,
        );
        expect(
          inDir(target, '$dbFileName.plaintext-old').readAsStringSync(),
          'records',
        );
        expect(
          inDir(target, '$dbFileName.plaintext-old-wal').readAsStringSync(),
          'wal',
        );
        expect(
          inDir(target, '$dbFileName.encrypting').readAsStringSync(),
          'copy',
        );
        expect(inDir(target, '$dbFileName.relocating').existsSync(), isFalse);
        expect(await hasDatabaseFiles(legacy), isFalse);
      },
    );

    test('without a marker, side files left alone in the old folder stop '
        'everything', () async {
      target.createSync(recursive: true);
      inDir(target, dbFileName).writeAsStringSync('main');
      inDir(legacy, '$dbFileName-wal').writeAsStringSync('wal');
      await expectLater(
        relocateLegacyDatabase(from: legacy, to: target),
        throwsA(isA<RelocationIncompleteException>()),
      );
      expect(inDir(legacy, '$dbFileName-wal').readAsStringSync(), 'wal');
      expect(inDir(target, dbFileName).readAsStringSync(), 'main');
    });

    test('side files alone in the target, with nothing to move, are not a '
        'new install', () async {
      target.createSync(recursive: true);
      inDir(target, '$dbFileName-wal').writeAsStringSync('wal');
      await expectLater(
        relocateLegacyDatabase(from: legacy, to: target),
        throwsA(isA<RelocationIncompleteException>()),
      );
      // Kept exactly as found.
      expect(inDir(target, '$dbFileName-wal').readAsStringSync(), 'wal');
    });

    test('only side files left behind are still moved', () async {
      target.createSync(recursive: true);
      inDir(target, '$dbFileName.relocating').writeAsStringSync('x');
      inDir(target, dbFileName).writeAsStringSync('main');
      inDir(legacy, '$dbFileName-shm').writeAsStringSync('shm');
      expect(
        await relocateLegacyDatabase(from: legacy, to: target),
        RelocationResult.moved,
      );
      expect(inDir(target, '$dbFileName-shm').readAsStringSync(), 'shm');
    });

    test('a finished move just clears its marker', () async {
      target.createSync(recursive: true);
      inDir(target, '$dbFileName.relocating').writeAsStringSync('x');
      inDir(target, dbFileName).writeAsStringSync('main');
      expect(
        await relocateLegacyDatabase(from: legacy, to: target),
        RelocationResult.nothingToMove,
      );
      expect(inDir(target, '$dbFileName.relocating').existsSync(), isFalse);
    });

    test('every complete move leaves no marker behind', () async {
      inDir(legacy, dbFileName).writeAsStringSync('main');
      await relocateLegacyDatabase(from: legacy, to: target);
      expect(inDir(target, '$dbFileName.relocating').existsSync(), isFalse);
    });

    test(
      'without a marker, a working database in each folder is kept apart',
      () async {
        target.createSync(recursive: true);
        inDir(target, dbFileName).writeAsStringSync('other');
        inDir(legacy, '$dbFileName.plaintext-old').writeAsStringSync('records');
        expect(
          await relocateLegacyDatabase(from: legacy, to: target),
          RelocationResult.keptBoth,
        );
      },
    );

    test('without a marker, conversion files split across folders stop '
        'everything', () async {
      target.createSync(recursive: true);
      inDir(target, '$dbFileName.encrypting').writeAsStringSync('copy');
      inDir(legacy, '$dbFileName.plaintext-old').writeAsStringSync('records');
      await expectLater(
        relocateLegacyDatabase(from: legacy, to: target),
        throwsA(isA<RelocationIncompleteException>()),
      );
      expect(
        inDir(target, '$dbFileName.encrypting').readAsStringSync(),
        'copy',
      );
      expect(
        inDir(legacy, '$dbFileName.plaintext-old').readAsStringSync(),
        'records',
      );
    });
  });
}
