import 'package:drift/native.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/repositories/cycle_log_repository.dart';
import 'package:flutter_test/flutter_test.dart';

CycleDayLog _log(
  DateTime date, {
  FlowLevel level = FlowLevel.medium,
  String? id,
}) {
  return CycleDayLog(
    id: id ?? 'log-${date.toIso8601String()}',
    date: date,
    flowLevel: level,
    painLevel: null,
    note: null,
    createdAt: date,
    updatedAt: date,
  );
}

void main() {
  late AppDatabase db;
  late DriftCycleLogRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = DriftCycleLogRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'upsert by date inserts then updates without duplicating rows',
    () async {
      final date = DateTime(2026, 5, 10);

      await repo.upsert(_log(date, level: FlowLevel.light, id: 'first'));
      await repo.upsert(_log(date, level: FlowLevel.heavy, id: 'second'));

      final all = await repo.all();
      expect(all, hasLength(1));
      expect(all.single.flowLevel, FlowLevel.heavy);
    },
  );

  test('watchForDate emits null then the inserted log', () async {
    final date = DateTime(2026, 5, 10);
    final stream = repo.watchForDate(date);
    final emissions = <CycleDayLog?>[];
    final sub = stream.listen(emissions.add);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    await repo.upsert(_log(date, level: FlowLevel.medium));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    await sub.cancel();
    expect(emissions.first, isNull);
    expect(emissions.last, isNotNull);
    expect(emissions.last!.flowLevel, FlowLevel.medium);
  });

  test('watchMonth scopes to the given month', () async {
    await repo.upsert(_log(DateTime(2026, 4, 30), id: 'apr'));
    await repo.upsert(_log(DateTime(2026, 5, 1), id: 'may1'));
    await repo.upsert(_log(DateTime(2026, 5, 31), id: 'may31'));
    await repo.upsert(_log(DateTime(2026, 6, 1), id: 'jun'));

    final mayLogs = await repo.watchMonth(DateTime(2026, 5, 15)).first;

    expect(mayLogs.map((l) => l.id), ['may1', 'may31']);
  });

  test('recent returns most-recent first up to limit', () async {
    for (var i = 1; i <= 5; i++) {
      await repo.upsert(_log(DateTime(2026, 5, i)));
    }

    final recent = await repo.recent(limit: 3);
    expect(recent.map((l) => l.date.day), [5, 4, 3]);
  });

  test('deleteForDate removes the matching row', () async {
    final date = DateTime(2026, 5, 10);
    await repo.upsert(_log(date));
    await repo.deleteForDate(date);

    expect(await repo.all(), isEmpty);
  });
}
