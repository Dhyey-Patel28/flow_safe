import 'dart:io';

import 'package:flow_safe/services/backup/user_file_access.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('only FlowSafe export names count as export copies', () {
    expect(ExportStaging.isExportCopy('FlowSafe-2026-12-17.json'), isTrue);
    expect(ExportStaging.isExportCopy('FlowSafe-2026-12-17.csv'), isTrue);
    expect(ExportStaging.isExportCopy('FlowSafe-2026-12-17.flowsafe'), isTrue);
    expect(ExportStaging.isExportCopy('FlowSafe-notes.json'), isFalse);
    expect(ExportStaging.isExportCopy('FlowSafe-2026-12-17.json.bak'), isFalse);
  });

  test('recovery copies are staged and cleaned like exports', () {
    expect(
      ExportStaging.isExportCopy('FlowSafe-recovery-2026-12-17.recovery'),
      isTrue,
    );
    expect(
      ExportStaging.isExportCopy('FlowSafe-recovery-notes.recovery'),
      isFalse,
    );
    expect(
      ExportStaging.isExportCopy('FlowSafe-recovery-2026-12-17.recovery.bak'),
      isFalse,
    );
  });

  test('names FlowSafe never generates are not touched', () {
    for (final name in [
      'FlowSafe-2026-12-17.recovery',
      'FlowSafe-recovery-2026-12-17.csv',
      'FlowSafe-recovery-2026-12-17.json',
      'FlowSafe-recovery-2026-12-17.flowsafe',
    ]) {
      expect(ExportStaging.isExportCopy(name), isFalse, reason: name);
    }
  });

  test('clean-up removes a staged recovery copy', () async {
    final dir = Directory.systemTemp.createTempSync('flowsafe_staging_rec');
    addTearDown(() => dir.deleteSync(recursive: true));
    File(
      p.join(dir.path, 'FlowSafe-recovery-2026-12-17.recovery'),
    ).writeAsStringSync('encrypted');
    expect(await ExportStaging.cleanUp(dir), isTrue);
    expect(dir.listSync(), isEmpty);
  });

  test('clean-up removes export copies and nothing else', () async {
    final dir = Directory.systemTemp.createTempSync('flowsafe_staging');
    addTearDown(() => dir.deleteSync(recursive: true));
    File(p.join(dir.path, 'FlowSafe-2026-12-17.csv')).writeAsStringSync('x');
    File(p.join(dir.path, 'notes.txt')).writeAsStringSync('keep');
    await ExportStaging.cleanUp(dir);
    expect(dir.listSync().map((e) => p.basename(e.path)), ['notes.txt']);
  });

  group('saving through a staged copy', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('flowsafe_save'));
    tearDown(() => dir.deleteSync(recursive: true));

    const name = 'FlowSafe-2026-12-17.csv';

    test('an encrypted recovery copy that cannot be removed is retried, '
        'not reported as a readable copy', () async {
      const recoveryName = 'FlowSafe-recovery-2026-12-17.recovery';
      final saved = await saveWithStaging(
        suggestedName: recoveryName,
        stagesInDocuments: true,
        documents: () async => throw const FileSystemException('no Documents'),
        pick: () async => '/somewhere/$recoveryName',
      );
      expect(saved, isTrue);
    });

    test('a dialog error is rethrown once the copy is cleaned up', () async {
      await expectLater(
        saveWithStaging(
          suggestedName: name,
          stagesInDocuments: true,
          documents: () async => dir,
          pick: () async {
            File(p.join(dir.path, name)).writeAsStringSync('rows');
            throw const FileSystemException('dialog failed');
          },
        ),
        throwsA(isA<FileSystemException>()),
      );
      expect(File(p.join(dir.path, name)).existsSync(), isFalse);
    });

    test(
      'a failed check with a failed dialog is reported as a left copy',
      () async {
        await expectLater(
          saveWithStaging(
            suggestedName: name,
            stagesInDocuments: true,
            documents: () async =>
                throw const FileSystemException('no Documents'),
            pick: () async => throw const FileSystemException('dialog failed'),
          ),
          throwsA(
            isA<ExportCopyLeftException>().having(
              (e) => e.saved,
              'saved',
              false,
            ),
          ),
        );
      },
    );

    test('an unrelated older leftover is not blamed on this export', () async {
      // A directory with an export name can't be removed by clean-up.
      Directory(p.join(dir.path, 'FlowSafe-2026-01-01.csv')).createSync();
      expect(
        await saveWithStaging(
          suggestedName: name,
          stagesInDocuments: true,
          documents: () async => dir,
          pick: () async => 'saved',
        ),
        isTrue,
      );
    });

    test('an encrypted copy that failed to clean up is not reported', () async {
      expect(
        await saveWithStaging(
          suggestedName: 'FlowSafe-2026-12-17.flowsafe',
          stagesInDocuments: true,
          documents: () async =>
              throw const FileSystemException('no Documents'),
          pick: () async => 'saved',
        ),
        isTrue,
      );
    });
  });
}
