import 'package:drift/drift.dart' hide isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;

int _unixSeconds(DateTime local) => local.millisecondsSinceEpoch ~/ 1000;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  for (final from in [2, 3]) {
    test(
      'upgrading v$from to v4 yields the same schema as a fresh install',
      () async {
        final connection = await verifier.startAt(from);
        final db = AppDatabase.forTesting(connection);
        await verifier.migrateAndValidate(db, 4);
        await db.close();
      },
    );
  }

  test(
    'v3 to v4 keeps every record and starts with no committed restore',
    () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 3,
        newVersion: 4,
        createOld: v3.DatabaseAtV3.new,
        createNew: v4.DatabaseAtV4.new,
        openTestedDatabase: AppDatabase.forTesting,
        createItems: (batch, oldDb) {
          batch.insert(
            oldDb.cycleDayLogs,
            v3.CycleDayLogsCompanion.insert(
              id: 'a',
              date: '2026-03-01',
              flowLevel: const Value('heavy'),
              painLevel: const Value(6),
              note: const Value('cramps'),
              createdAt: 1,
              updatedAt: 2,
            ),
          );
          batch.insert(
            oldDb.settingsKv,
            v3.SettingsKvCompanion.insert(
              id: const Value(1),
              onboardingCompleted: const Value(1),
              notificationPrivacyMode: const Value('helpful'),
            ),
          );
        },
        validateItems: (newDb) async {
          final log = await newDb.select(newDb.cycleDayLogs).getSingle();
          expect(
            (log.id, log.date, log.flowLevel, log.painLevel, log.note),
            ('a', '2026-03-01', 'heavy', 6, 'cramps'),
          );
          final settings = await newDb.select(newDb.settingsKv).getSingle();
          expect(settings.onboardingCompleted, 1);
          expect(settings.notificationPrivacyMode, 'helpful');
          expect(settings.committedRestoreId, isNull);
        },
      );
    },
  );

  test(
    'v2 to v4 keeps every record and converts days to calendar dates',
    () async {
      final created = DateTime(2026, 1, 1, 9);
      final older = DateTime(2026, 3, 9, 8);
      final newer = DateTime(2026, 3, 10, 21);

      await verifier.testWithDataIntegrity(
        oldVersion: 2,
        newVersion: 4,
        createOld: v2.DatabaseAtV2.new,
        createNew: v4.DatabaseAtV4.new,
        openTestedDatabase: AppDatabase.forTesting,
        createItems: (batch, oldDb) {
          batch.insertAll(oldDb.cycleDayLogs, [
            // Written at local midnight, as v2 always did.
            v2.CycleDayLogsCompanion.insert(
              id: 'a',
              date: _unixSeconds(DateTime(2026, 3, 1)),
              flowLevel: 'heavy',
              painLevel: const Value(6),
              note: const Value('cramps'),
              createdAt: _unixSeconds(created),
              updatedAt: _unixSeconds(created),
            ),
            // Midnight of Mar 2 written in a zone 5h ahead of today's zone
            // reads back as 19:00 on Mar 1. It must stay Mar 2.
            v2.CycleDayLogsCompanion.insert(
              id: 'b',
              date: _unixSeconds(DateTime(2026, 3, 1, 19)),
              flowLevel: 'none',
              createdAt: _unixSeconds(created),
              updatedAt: _unixSeconds(created),
            ),
            // Two instants that both round to Mar 10: keep the newer edit.
            v2.CycleDayLogsCompanion.insert(
              id: 'old-edit',
              date: _unixSeconds(DateTime(2026, 3, 9, 23)),
              flowLevel: 'light',
              createdAt: _unixSeconds(created),
              updatedAt: _unixSeconds(older),
            ),
            v2.CycleDayLogsCompanion.insert(
              id: 'new-edit',
              date: _unixSeconds(DateTime(2026, 3, 10)),
              flowLevel: 'medium',
              createdAt: _unixSeconds(created),
              updatedAt: _unixSeconds(newer),
            ),
          ]);
          batch.insert(
            oldDb.symptomLogs,
            v2.SymptomLogsCompanion.insert(
              id: 's1',
              date: _unixSeconds(DateTime(2026, 3, 1)),
              symptomId: 'headache',
              severity: 2,
            ),
          );
          batch.insert(
            oldDb.settingsKv,
            v2.SettingsKvCompanion.insert(
              id: const Value(1),
              appLockEnabled: const Value(1),
              onboardingCompleted: const Value(1),
              notificationPrivacyMode: const Value('helpful'),
            ),
          );
        },
        validateItems: (newDb) async {
          final logs = await (newDb.select(
            newDb.cycleDayLogs,
          )..orderBy([(t) => OrderingTerm.asc(t.date)])).get();
          expect(logs.map((l) => (l.id, l.date, l.flowLevel)).toList(), [
            ('a', '2026-03-01', 'heavy'),
            ('b', '2026-03-02', 'none'),
            ('new-edit', '2026-03-10', 'medium'),
          ]);
          final first = logs.first;
          expect(first.painLevel, 6);
          expect(first.note, 'cramps');
          expect(first.createdAt, _unixSeconds(created));

          final symptoms = await newDb.select(newDb.symptomLogs).get();
          expect(symptoms.single.date, '2026-03-01');
          expect(symptoms.single.symptomId, 'headache');

          final settings = await newDb.select(newDb.settingsKv).getSingle();
          expect(settings.onboardingCompleted, 1);
          expect(settings.notificationPrivacyMode, 'helpful');
        },
      );
    },
  );

  test('an interrupted upgrade leaves the old database untouched', () async {
    final schema = await verifier.schemaAt(2);
    final raw = schema.rawDatabase;
    raw.execute(
      'INSERT INTO cycle_day_logs (id, date, flow_level, created_at, '
      "updated_at) VALUES ('good', 1772323200, 'heavy', 1, 2)",
    );
    // A symptom whose date can't be converted makes the rebuild fail while
    // reinserting, after both old tables were dropped inside the
    // transaction.
    raw.execute(
      'INSERT INTO symptom_logs (id, date, symptom_id, severity) '
      "VALUES ('s', 'not a date', 'cramps', 2)",
    );
    final db = AppDatabase.forTesting(schema.newConnection());
    await expectLater(db.select(db.cycleDayLogs).get(), throwsA(anything));
    await db.close().catchError((_) {});

    expect(raw.select('PRAGMA user_version').single.values.single, 2);
    final logs = raw.select('SELECT id, date FROM cycle_day_logs');
    expect(
      [for (final r in logs) (r['id'], r['date'])],
      [('good', 1772323200)],
    );
    expect(raw.select('SELECT id FROM symptom_logs').single['id'], 's');
  });

  test('a fresh v4 database rejects a second log for the same day', () async {
    final connection = await verifier.startAt(4);
    final db = v4.DatabaseAtV4(connection);
    final row = v4.CycleDayLogsCompanion.insert(
      id: 'x',
      date: '2026-04-01',
      createdAt: 0,
      updatedAt: 0,
    );
    await db.into(db.cycleDayLogs).insert(row);
    await expectLater(
      db.into(db.cycleDayLogs).insert(row.copyWith(id: const Value('y'))),
      throwsA(isA<Exception>()),
    );
    await db.close();
  });
}
