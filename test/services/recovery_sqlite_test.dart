import 'dart:io';

import 'package:flow_safe/data/local_db/database_location.dart';
import 'package:flow_safe/services/recovery/recovery_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

/// Uses a real SQLite database whose newest rows live only in the
/// write-ahead log, which is the case an interrupted move must not break.
void main() {
  test('records committed to the WAL survive an interruption after every '
      'single move, because the files always stay together', () async {
    for (var stopAfter = 1; stopAfter <= 2; stopAfter++) {
      final root = Directory.systemTemp.createTempSync('flowsafe_rec_sql');
      addTearDown(() => root.deleteSync(recursive: true));
      final data = Directory(p.join(root.path, 'data'))..createSync();
      final old = Directory(p.join(root.path, 'docs'))..createSync();
      final dbPath = p.join(data.path, dbFileName);

      // Build the database, keep the connection open so the WAL is not
      // checkpointed, and copy the files as a crash would leave them.
      final db = sqlite3.open(p.join(root.path, 'live.sqlite'));
      db.execute('PRAGMA journal_mode = WAL');
      db.execute('PRAGMA wal_autocheckpoint = 0');
      db.execute('CREATE TABLE t (id INTEGER PRIMARY KEY, v TEXT)');
      for (var i = 0; i < 20; i++) {
        db.execute('INSERT INTO t (v) VALUES (?)', ['row $i']);
      }
      File(p.join(root.path, 'live.sqlite')).copySync(dbPath);
      File(p.join(root.path, 'live.sqlite-wal')).copySync('$dbPath-wal');
      db.close();
      expect(File('$dbPath-wal').lengthSync(), greaterThan(0));

      RecoveryService make({void Function(int)? hook}) => RecoveryService(
        dataDirectory: () async => data,
        legacyDirectory: () async => old,
        afterEachMove: hook,
      );

      await expectLater(
        make(
          hook: (n) {
            if (n == stopAfter) throw const FileSystemException('stopped');
          },
        ).setAside(),
        throwsA(isA<FileSystemException>()),
      );
      await make().finishInterrupted();

      final folder = data.listSync().whereType<Directory>().singleWhere(
        (d) => p.basename(d.path).startsWith('set-aside-'),
      );
      expect(File(dbPath).existsSync(), isFalse);

      // Opening the moved pair gives back every committed row.
      final moved = sqlite3.open(p.join(folder.path, dbFileName));
      final rows = moved.select('SELECT count(*) AS n FROM t').single['n'];
      moved.close();
      expect(rows, 20, reason: 'interrupted after $stopAfter');
    }
  });
}
