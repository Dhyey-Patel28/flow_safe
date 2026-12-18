import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show LazyDatabase;
import 'package:drift/native.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/local_db/database_encryption.dart';
import 'package:flow_safe/data/repositories/cycle_log_repository.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regression test: "Delete all data" hung on Android because Drift's
/// close() waits for query streams, and Riverpod pauses the streams of
/// screens that are not visible.
void main() {
  test(
    'closeConnection finishes and releases the file even with a paused listener',
    () async {
      final dir = Directory.systemTemp.createTempSync('flowsafe_close');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final file = File('${dir.path}/flow_safe.sqlite');
      final hex = await DatabaseEncryption.prepare(
        file,
        InMemoryDeviceKeyStore(),
      );
      // Same shape as the app: lazy + background isolate + encryption.
      final db = AppDatabase.forTesting(
        LazyDatabase(
          () async => NativeDatabase.createInBackground(
            file,
            setup: (d) => DatabaseEncryption.applyKey(d, hex),
          ),
        ),
      );
      final sub = DriftCycleLogRepository(db).watchAll().listen((_) {});
      await DriftCycleLogRepository(db).all();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      sub.pause(); // what Riverpod does for an off-screen page

      // Plain close() would never complete here.
      expect(
        await db
            .close()
            .then((_) => 'closed')
            .timeout(const Duration(seconds: 2), onTimeout: () => 'hangs'),
        'hangs',
      );

      await db.closeConnection().timeout(const Duration(seconds: 10));
      // Windows refuses to delete a file that is still open, so this proves
      // the connection really released the database.
      file.deleteSync();
      expect(file.existsSync(), isFalse);
      unawaited(sub.cancel());
    },
  );
}
