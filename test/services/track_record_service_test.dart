import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/services/predictions/track_record_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fixtures.dart';

void main() {
  const svc = TrackRecordService();

  /// Periods starting every [gap] days from [first], each 4 days long.
  List<dynamic> history(DateTime first, List<int> gaps) {
    final logs = <dynamic>[];
    var start = first;
    logs.addAll(consecutiveFlow(start, 4));
    for (final gap in gaps) {
      start = start.add(Duration(days: gap));
      logs.addAll(consecutiveFlow(start, 4));
    }
    return logs;
  }

  test('nothing to compare with fewer than two periods', () {
    final r = svc.evaluate(history(DateTime(2026, 1, 1), const []).cast());
    expect(r.evaluated, 0);
    expect(r.meanAbsoluteErrorDays, isNull);
  });

  test('regular cycles are mostly inside the window', () {
    final r = svc.evaluate(
      history(DateTime(2025, 1, 1), const [28, 28, 28, 28, 28, 28]).cast(),
    );
    expect(r.evaluated, 6);
    expect(r.hits, r.evaluated);
    expect(r.meanAbsoluteErrorDays, lessThan(3));
  });

  test('cycles that never fit the prior show up as misses, not hidden', () {
    // 55-day cycles are far outside a window centred near 29 days at first.
    final r = svc.evaluate(
      history(DateTime(2025, 1, 1), const [55, 55, 55, 55]).cast(),
    );
    expect(r.evaluated, 4);
    expect(r.misses, greaterThan(0));
    expect(r.meanAbsoluteErrorDays, greaterThan(5));
  });

  test('a period start that is not counted is ignored', () {
    final logs = [
      ...consecutiveFlow(DateTime(2026, 1, 1), 3),
      logFor(DateTime(2026, 1, 4), flowLevel: FlowLevel.none),
      ...consecutiveFlow(DateTime(2026, 1, 7), 2),
      logFor(DateTime(2026, 1, 9), flowLevel: FlowLevel.none),
    ];
    expect(svc.evaluate(logs).evaluated, 0);
  });
}
