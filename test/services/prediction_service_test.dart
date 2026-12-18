import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/cycle_prediction.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/services/predictions/prediction_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fixtures.dart';

void main() {
  PredictionService serviceAt(DateTime now) =>
      PredictionService(clock: () => now);

  final first = DateTime(2025, 1, 6);

  DateTime lastStartOf(List<int> cycles) => DateTime(
    first.year,
    first.month,
    first.day + cycles.fold(0, (a, b) => a + b),
  );

  CyclePrediction estimate(List<int> cycles, {DateTime? now}) {
    final logs = periodsWithCycles(first, cycles);
    final outcome = serviceAt(
      now ?? lastStartOf(cycles).add(const Duration(days: 3)),
    ).predict(logs);
    expect(outcome, isA<CyclePrediction>());
    return outcome as CyclePrediction;
  }

  group('no invented predictions', () {
    test('nothing logged gives no estimate (no 28-day default)', () {
      expect(
        serviceAt(DateTime(2026)).predict(const []),
        isA<NoPeriodsLogged>(),
      );
    });

    test('spotting only gives no estimate', () {
      final logs = [
        logFor(DateTime(2026, 1, 1), flowLevel: FlowLevel.spotting),
        logFor(DateTime(2026, 1, 29), flowLevel: FlowLevel.spotting),
      ];
      expect(
        serviceAt(DateTime(2026, 2)).predict(logs),
        isA<NoPeriodsLogged>(),
      );
    });

    test('one period gives a wide estimate marked as population-based', () {
      final logs = consecutiveFlow(DateTime(2026, 1, 1), 5);
      final outcome = serviceAt(DateTime(2026, 1, 10)).predict(logs);
      expect(outcome, isA<PopulationEstimate>());
      final p = outcome as PopulationEstimate;
      expect(p.lastPeriodStart, DateTime(2026, 1, 1));
      expect(p.typicalCycleDays, 29);
      expect(p.halfWidthDays, 7);
      // Day 22 to day 36 after the start: about 80% of next cycles.
      expect(p.windowStart, DateTime(2026, 1, 23));
      expect(p.windowEnd, DateTime(2026, 2, 6));
      expect(p.timing, PredictionTiming.upcoming);
    });

    test('a gap too short to be a cycle is not used as one', () {
      final logs = [
        ...consecutiveFlow(DateTime(2026, 1, 1), 3),
        logFor(DateTime(2026, 1, 4), flowLevel: FlowLevel.none),
        logFor(DateTime(2026, 1, 5), flowLevel: FlowLevel.none),
        logFor(DateTime(2026, 1, 8)),
      ];
      expect(
        serviceAt(DateTime(2026, 1, 10)).predict(logs),
        isA<PopulationEstimate>(),
      );
    });
  });

  group('window width reflects history and variability', () {
    test('a months-long gap is treated as unlogged periods, not a cycle', () {
      final logs = periodsWithCycles(first, [28, 200, 29]);
      final outcome = serviceAt(
        lastStartOf([28, 200, 29]).add(const Duration(days: 3)),
      ).predict(logs);
      expect(outcome, isA<CyclePrediction>());
      final p = outcome as CyclePrediction;
      expect(p.cyclesUsed, 2);
      expect(p.typicalCycleDays, lessThan(40));
    });

    test('a single cycle gives a wide, low-confidence window', () {
      final p = estimate([30]);
      expect(p.typicalCycleDays, 30);
      expect(p.halfWidthDays, 5);
      expect(p.confidence, PredictionConfidence.low);
      final centre = lastStartOf([30]).add(const Duration(days: 30));
      expect(
        p.windowStart,
        DateTime(centre.year, centre.month, centre.day - 5),
      );
      expect(p.windowEnd, DateTime(centre.year, centre.month, centre.day + 5));
    });

    test('one unusual cycle is blended with the population model', () {
      final p = estimate([40]);
      expect(p.typicalCycleDays, 40);
      expect(p.leansOnPopulationModel, isTrue);
      final centre = lastStartOf([40]).add(const Duration(days: 36));
      expect(
        p.windowStart,
        DateTime(centre.year, centre.month, centre.day - 5),
      );
    });

    test('from three cycles on, only personal history sets the centre', () {
      final p = estimate([40, 40, 40]);
      expect(p.leansOnPopulationModel, isFalse);
      final centre = lastStartOf([40, 40, 40]).add(const Duration(days: 40));
      expect(
        p.windowStart,
        DateTime(centre.year, centre.month, centre.day - 3),
      );
    });

    test('many regular cycles give a narrow, high-confidence window', () {
      final p = estimate([28, 28, 29, 28, 27, 28]);
      expect(p.typicalCycleDays, 28);
      expect(p.halfWidthDays, 2);
      expect(p.cyclesUsed, 6);
      expect(p.confidence, PredictionConfidence.high);
    });

    test('irregular cycles widen the window', () {
      final p = estimate([24, 35, 29, 41, 26]);
      expect(p.typicalCycleDays, 29);
      expect(p.halfWidthDays, 6);
      expect(p.confidence, PredictionConfidence.medium);
    });

    test('very irregular cycles stay low confidence despite history', () {
      final p = estimate([21, 45, 30, 60, 25]);
      expect(p.halfWidthDays, greaterThanOrEqualTo(7));
      expect(p.confidence, PredictionConfidence.low);
    });

    test(
      'one forgotten period does not blow up an otherwise regular window',
      () {
        final p = estimate([28, 29, 28, 57, 28, 30, 29, 28]);
        expect(p.typicalCycleDays, 28.5);
        expect(p.halfWidthDays, 2);
      },
    );

    test('a very wide window never starts before a plausible next period', () {
      final p = estimate([28, 28, 100]);
      final last = lastStartOf([28, 28, 100]);
      expect(
        p.windowStart.isBefore(DateTime(last.year, last.month, last.day + 10)),
        isFalse,
      );
      expect(p.confidence, PredictionConfidence.low);
    });

    test('only the most recent 12 cycles are used', () {
      final p = estimate([...List.filled(10, 40), ...List.filled(12, 28)]);
      expect(p.cyclesUsed, 12);
      expect(p.typicalCycleDays, 28);
    });
  });

  group('timing relative to today', () {
    final cycles = [28, 28, 28, 28, 28, 28];
    final nextCentre = lastStartOf(cycles).add(const Duration(days: 28));

    test('before the window', () {
      final p = estimate(
        cycles,
        now: nextCentre.subtract(const Duration(days: 10)),
      );
      expect(p.timing, PredictionTiming.upcoming);
    });

    test('inside the window', () {
      final p = estimate(cycles, now: nextCentre);
      expect(p.timing, PredictionTiming.withinWindow);
    });

    test('after the window is reported as past, not late', () {
      final p = estimate(cycles, now: nextCentre.add(const Duration(days: 9)));
      expect(p.timing, PredictionTiming.pastWindow);
    });
  });

  group('the label never contradicts the history', () {
    test('one far-out cycle among regular ones rules out the top label', () {
      final p = estimate([28, 28, 28, 28, 28, 100]);
      expect(p.cyclesOutsideWindow, 1);
      expect(p.confidence, isNot(PredictionConfidence.high));
    });

    test('one unusual cycle: the window reaches the person\'s own length', () {
      final p = estimate([100]);
      final last = lastStartOf([100]);
      expect(
        p.windowEnd.isBefore(DateTime(last.year, last.month, last.day + 100)),
        isFalse,
      );
      expect(p.confidence, PredictionConfidence.low);
    });

    test('a typical single cycle keeps the usual window', () {
      expect(
        estimate([29]).halfWidthDays,
        PredictionService.minHalfWidthFor(1),
      );
    });
  });

  group('starts FlowSafe can\'t count', () {
    List<CycleDayLog> withCloseBleed(List<int> cycles, int daysAfter) {
      final logs = periodsWithCycles(first, cycles);
      final last = lastStartOf(cycles);
      return logs
        ..add(
          logFor(last.add(const Duration(days: 4)), flowLevel: FlowLevel.none),
        )
        ..add(
          logFor(last.add(const Duration(days: 5)), flowLevel: FlowLevel.none),
        )
        ..addAll(consecutiveFlow(last.add(Duration(days: daysAfter)), 3));
    }

    test('bleeding 7 days after a start keeps the estimate anchored', () {
      final cycles = [28, 28, 28, 28, 28, 28];
      final last = lastStartOf(cycles);
      final outcome = serviceAt(
        last.add(const Duration(days: 12)),
      ).predict(withCloseBleed(cycles, 7));
      final p = outcome as CyclePrediction;
      expect(p.lastPeriodStart, last);
      expect(p.recentStartNotCounted, isTrue);
      expect(p.confidence, PredictionConfidence.low);
    });

    test('the outside count matches the window as shown', () {
      final p = estimate([28, 28, 28, 29, 29, 31]);
      final lo = p.windowStart.difference(p.lastPeriodStart).inDays;
      final hi = p.windowEnd.difference(p.lastPeriodStart).inDays;
      final shownOutside = [
        28,
        28,
        28,
        29,
        29,
        31,
      ].where((l) => l < lo || l > hi).length;
      expect(p.cyclesOutsideWindow, shownOutside);
    });
  });
}
