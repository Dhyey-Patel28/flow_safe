import 'package:drift/native.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/repositories/symptom_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftSymptomRepository repo;
  final day = DateTime(2026, 5, 4);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = DriftSymptomRepository(db);
  });
  tearDown(() => db.close());

  test(
    'replaceForDate adds, changes and removes symptoms independently',
    () async {
      await repo.replaceForDate(day, {'cramps': 2, 'headache': 1});
      var rows = await repo.listForDate(day);
      expect(
        {for (final r in rows) r.symptomId: r.severity},
        {'cramps': 2, 'headache': 1},
      );
      final crampsId = rows.firstWhere((r) => r.symptomId == 'cramps').id;

      await repo.replaceForDate(day, {'cramps': 2, 'fatigue': 3});
      rows = await repo.listForDate(day);
      expect(
        {for (final r in rows) r.symptomId: r.severity},
        {'cramps': 2, 'fatigue': 3},
      );
      // An unchanged symptom keeps its record.
      expect(rows.firstWhere((r) => r.symptomId == 'cramps').id, crampsId);

      await repo.replaceForDate(day, {});
      expect(await repo.listForDate(day), isEmpty);
    },
  );

  test('other days are untouched', () async {
    final other = DateTime(2026, 5, 5);
    await repo.replaceForDate(other, {'nausea': 1});
    await repo.replaceForDate(day, {'cramps': 1});
    await repo.replaceForDate(day, {});
    expect((await repo.listForDate(other)).length, 1);
  });
}
