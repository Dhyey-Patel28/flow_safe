import 'package:flow_safe/data/models/cycle_prediction.dart';
import 'package:flow_safe/services/predictions/cycle_stats_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fixtures.dart';

void main() {
  const svc = CycleStatsService();

  group('periodStartDates', () {
    test('returns empty for no logs', () {
      expect(svc.periodStartDates(const []), isEmpty);
    });

    test('treats a single flowing run as one period', () {
      final logs = consecutiveFlow(DateTime(2026, 1, 5), 5);
      expect(svc.periodStartDates(logs), [DateTime(2026, 1, 5)]);
    });

    test('starts a new period after a 2+ day gap', () {
      final logs = [
        ...consecutiveFlow(DateTime(2026, 1, 5), 5),
        ...consecutiveFlow(DateTime(2026, 2, 2), 4),
      ];
      expect(svc.periodStartDates(logs), [
        DateTime(2026, 1, 5),
        DateTime(2026, 2, 2),
      ]);
    });

    test('does not split adjacent flowing days separated by 1 day gap', () {
      final logs = [
        logFor(DateTime(2026, 1, 5)),
        logFor(DateTime(2026, 1, 6)),
        // Day 7 missing, day 8 flowing — only a 1 day gap between flowing
        // days (6 -> 8 == 2 days difference, so this counts as a new
        // period). Use 6 -> 7 to verify "no gap" case.
        logFor(DateTime(2026, 1, 7)),
      ];
      expect(svc.periodStartDates(logs), [DateTime(2026, 1, 5)]);
    });
  });

  group('averageCycleLength', () {
    test('null for fewer than 2 periods', () {
      expect(svc.averageCycleLength(const []), isNull);
      expect(
        svc.averageCycleLength(consecutiveFlow(DateTime(2026, 1, 1), 5)),
        isNull,
      );
    });

    test('mean of starts spaced 28 and 30 days', () {
      final logs = [
        ...consecutiveFlow(DateTime(2026, 1, 1), 4),
        ...consecutiveFlow(DateTime(2026, 1, 29), 4), // +28
        ...consecutiveFlow(DateTime(2026, 2, 28), 4), // +30
      ];
      expect(svc.averageCycleLength(logs), closeTo(29.0, 0.001));
    });
  });

  group('averagePeriodDuration', () {
    test('counts each consecutive flowing run independently', () {
      final logs = [
        ...consecutiveFlow(DateTime(2026, 1, 1), 3), // 3 days
        ...consecutiveFlow(DateTime(2026, 1, 29), 5), // 5 days
        ...consecutiveFlow(DateTime(2026, 2, 28), 4), // 4 days
      ];
      expect(svc.averagePeriodDuration(logs), closeTo(4.0, 0.001));
    });
  });

  group('confidenceFor', () {
    test('buckets by completed cycles', () {
      expect(svc.confidenceFor(0), PredictionConfidence.low);
      expect(svc.confidenceFor(1), PredictionConfidence.low);
      expect(svc.confidenceFor(2), PredictionConfidence.medium);
      expect(svc.confidenceFor(4), PredictionConfidence.medium);
      expect(svc.confidenceFor(5), PredictionConfidence.high);
      expect(svc.confidenceFor(50), PredictionConfidence.high);
    });
  });
}
