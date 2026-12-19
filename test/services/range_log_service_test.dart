import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/repositories_memory/in_memory_cycle_log_repository.dart';
import 'package:flow_safe/services/logging/range_log_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fixtures.dart';

void main() {
  final today = DateTime(2026, 12, 18);

  test('logs every day and never overwrites an existing day', () async {
    final repo = InMemoryCycleLogRepository();
    await repo.upsert(
      logFor(DateTime(2026, 12, 11), flowLevel: FlowLevel.heavy, note: 'keep'),
    );
    final result = await RangeLogService(repository: repo).logRange(
      start: DateTime(2026, 12, 10),
      end: DateTime(2026, 12, 14),
      level: FlowLevel.medium,
      today: today,
    );
    expect(result.added, 4);
    expect(result.skipped, 1);
    final all = await repo.all();
    expect(all.length, 5);
    final kept = all.singleWhere((l) => l.date.day == 11);
    expect(kept.flowLevel, FlowLevel.heavy);
    expect(kept.note, 'keep');
  });

  test('rejects future days, backwards ranges and very long ranges', () async {
    final svc = RangeLogService(repository: InMemoryCycleLogRepository());
    Future<void> run(DateTime s, DateTime e) =>
        svc.logRange(start: s, end: e, level: FlowLevel.light, today: today);
    expect(
      () => run(DateTime(2026, 12, 17), DateTime(2026, 12, 19)),
      throwsArgumentError,
    );
    expect(
      () => run(DateTime(2026, 12, 15), DateTime(2026, 12, 14)),
      throwsArgumentError,
    );
    expect(
      () => run(DateTime(2026, 11, 1), DateTime(2026, 11, 20)),
      throwsArgumentError,
    );
  });
}
