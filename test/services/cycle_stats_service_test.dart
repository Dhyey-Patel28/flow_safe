import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/services/predictions/cycle_stats_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fixtures.dart';

void main() {
  const svc = CycleStatsService();
  final longAgo = DateTime(2030);

  List<DateTime> starts(List logs) =>
      svc.periods(logs.cast(), today: longAgo).map((p) => p.start).toList();

  group('period detection', () {
    test('no logs means no periods', () {
      expect(svc.periods(const []), isEmpty);
    });

    test('consecutive bleeding days form one period', () {
      final logs = consecutiveFlow(DateTime(2026, 1, 5), 5);
      final periods = svc.periods(logs, today: longAgo);
      expect(periods, hasLength(1));
      expect(periods.single.start, DateTime(2026, 1, 5));
      expect(periods.single.lengthDays, 5);
    });

    test('one forgotten day mid-period does not create a new period', () {
      final logs = [
        logFor(DateTime(2026, 1, 5)),
        logFor(DateTime(2026, 1, 6)),
        // Jan 7 not logged.
        logFor(DateTime(2026, 1, 8)),
      ];
      expect(starts(logs), [DateTime(2026, 1, 5)]);
      expect(svc.cycleLengths(logs), isEmpty);
    });

    test(
      'several unlogged days are bridged while the span stays plausible',
      () {
        final logs = [
          logFor(DateTime(2026, 1, 5), flowLevel: FlowLevel.heavy),
          logFor(DateTime(2026, 1, 10), flowLevel: FlowLevel.light),
        ];
        final p = svc.periods(logs, today: longAgo).single;
        expect(p.start, DateTime(2026, 1, 5));
        expect(p.lengthDays, 6);
      },
    );

    test('a single "No flow" day inside a period does not split it', () {
      final logs = [
        logFor(DateTime(2026, 1, 5)),
        logFor(DateTime(2026, 1, 6), flowLevel: FlowLevel.none),
        logFor(DateTime(2026, 1, 7)),
      ];
      expect(starts(logs), [DateTime(2026, 1, 5)]);
    });

    test('two logged "No flow" days prove a period ended', () {
      final logs = [
        logFor(DateTime(2026, 1, 5)),
        logFor(DateTime(2026, 1, 6), flowLevel: FlowLevel.none),
        logFor(DateTime(2026, 1, 7), flowLevel: FlowLevel.none),
        logFor(DateTime(2026, 1, 8)),
      ];
      expect(starts(logs), [DateTime(2026, 1, 5), DateTime(2026, 1, 8)]);
    });

    test('pain- or note-only days are unknown, not "No flow"', () {
      final logs = [
        logFor(DateTime(2026, 1, 5)),
        logFor(DateTime(2026, 1, 6), noFlowRecorded: true, painLevel: 4),
        logFor(DateTime(2026, 1, 7), noFlowRecorded: true, note: 'tired'),
        logFor(DateTime(2026, 1, 8)),
      ];
      expect(starts(logs), [DateTime(2026, 1, 5)]);
    });

    test('bleeding beyond the plausible span starts a new period', () {
      final logs = [
        logFor(DateTime(2026, 1, 1)),
        // Nothing logged in between; Jan 12 would make an 12-day period.
        logFor(DateTime(2026, 1, 12)),
      ];
      expect(starts(logs), [DateTime(2026, 1, 1), DateTime(2026, 1, 12)]);
    });

    test('a fully logged long period stays one period', () {
      final logs = consecutiveFlow(DateTime(2026, 1, 1), 12);
      final p = svc.periods(logs, today: longAgo).single;
      expect(p.lengthDays, 12);
    });

    test('spotting alone never starts a period', () {
      final logs = [
        ...consecutiveFlow(DateTime(2026, 1, 1), 4),
        // Mid-cycle spotting.
        logFor(DateTime(2026, 1, 14), flowLevel: FlowLevel.spotting),
        logFor(DateTime(2026, 1, 15), flowLevel: FlowLevel.spotting),
      ];
      expect(starts(logs), [DateTime(2026, 1, 1)]);
    });

    test('spotting before bleeding does not move the start day', () {
      final logs = [
        logFor(DateTime(2026, 1, 1), flowLevel: FlowLevel.spotting),
        logFor(DateTime(2026, 1, 2), flowLevel: FlowLevel.spotting),
        ...consecutiveFlow(DateTime(2026, 1, 3), 4),
      ];
      expect(starts(logs), [DateTime(2026, 1, 3)]);
    });

    test('day arithmetic is unaffected by daylight-saving changes', () {
      // Spans the March and November DST changes in many time zones.
      final logs = periodsWithCycles(DateTime(2026, 2, 20), [28, 240]);
      expect(svc.cycleLengths(logs), [28, 240]);
      final p = svc.periods(logs, today: longAgo);
      expect(p.map((e) => e.lengthDays), everyElement(4));
    });
  });

  group('ongoing period', () {
    test('a period logged up to today may still be ongoing', () {
      final today = DateTime(2026, 3, 4);
      final logs = consecutiveFlow(DateTime(2026, 3, 2), 3);
      expect(svc.periods(logs, today: today).single.mayBeOngoing, isTrue);
      expect(svc.completedPeriodLengths(logs, today: today), isEmpty);
    });

    test('a logged "No flow" day after bleeding ends it', () {
      final today = DateTime(2026, 3, 5);
      final logs = [
        ...consecutiveFlow(DateTime(2026, 3, 2), 3),
        logFor(DateTime(2026, 3, 5), flowLevel: FlowLevel.none),
      ];
      expect(svc.periods(logs, today: today).single.mayBeOngoing, isFalse);
      expect(svc.completedPeriodLengths(logs, today: today), [3]);
    });

    test('a period whose last bleeding day is long past is complete', () {
      final logs = consecutiveFlow(DateTime(2026, 3, 2), 5);
      expect(svc.completedPeriodLengths(logs, today: DateTime(2026, 3, 20)), [
        5,
      ]);
    });
  });

  group('cycle lengths and median', () {
    test('cycle lengths are the gaps between period starts', () {
      final logs = periodsWithCycles(DateTime(2026, 1, 1), [28, 31, 26]);
      expect(svc.cycleLengths(logs), [28, 31, 26]);
    });

    test('median ignores a single outlier', () {
      expect(CycleStatsService.median([28, 29, 30, 58]), 29.5);
      expect(CycleStatsService.median([27, 28, 60]), 28);
      expect(CycleStatsService.median(const []), isNull);
    });
  });

  test('bleeding soon after a counted start is not counted as a period', () {
    final first = DateTime(2026, 1, 1);
    final logs = [
      ...consecutiveFlow(first, 4),
      logFor(DateTime(2026, 1, 5), flowLevel: FlowLevel.none),
      logFor(DateTime(2026, 1, 6), flowLevel: FlowLevel.none),
      ...consecutiveFlow(DateTime(2026, 1, 8), 2),
      logFor(DateTime(2026, 1, 10), flowLevel: FlowLevel.none),
      logFor(DateTime(2026, 1, 11), flowLevel: FlowLevel.none),
      ...consecutiveFlow(DateTime(2026, 1, 29), 5),
      logFor(DateTime(2026, 2, 3), flowLevel: FlowLevel.none),
      logFor(DateTime(2026, 2, 4), flowLevel: FlowLevel.none),
    ];
    expect(svc.periods(logs, today: longAgo), hasLength(3));
    expect(svc.countedPeriods(logs, today: longAgo), hasLength(2));
    expect(svc.countedPeriodLengths(logs, today: longAgo), [4, 5]);
    expect(svc.countedCycleLengths(logs), [28]);
  });

  test('a lone logged start day does not count as a 1-day period', () {
    final onlyStart = [
      logFor(DateTime(2026, 1, 1), flowLevel: FlowLevel.medium),
    ];
    expect(svc.countedPeriods(onlyStart, today: longAgo), hasLength(1));
    expect(svc.countedPeriodLengths(onlyStart, today: longAgo), isEmpty);

    final endLogged = [
      ...onlyStart,
      logFor(DateTime(2026, 1, 2), flowLevel: FlowLevel.none),
    ];
    expect(svc.countedPeriodLengths(endLogged, today: longAgo), [1]);
  });

  test('a lone start day only counts if the very next day says No flow', () {
    const stats = CycleStatsService();
    final logs = [
      logFor(DateTime(2026, 1, 1)),
      // Days 2 and 3 were never logged, so day 4's "No flow" proves nothing.
      logFor(DateTime(2026, 1, 4), flowLevel: FlowLevel.none),
    ];
    expect(
      stats.countedPeriodLengths(logs, today: DateTime(2026, 6, 1)),
      isEmpty,
    );
  });
}
