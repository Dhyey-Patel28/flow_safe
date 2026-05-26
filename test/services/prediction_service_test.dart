import 'package:flow_safe/data/models/cycle_prediction.dart';
import 'package:flow_safe/services/predictions/prediction_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fixtures.dart';

void main() {
  group('predictNextPeriodWindow', () {
    test(
      'falls back to a 28-day default with low confidence for empty history',
      () {
        final now = DateTime(2026, 6, 1);
        final svc = PredictionService(clock: () => now);

        final p = svc.predictNextPeriodWindow(const []);

        expect(p.confidence, PredictionConfidence.low);
        expect(p.predictedStartMin, now.add(const Duration(days: 27)));
        expect(p.predictedStartMax, now.add(const Duration(days: 32)));
      },
    );

    test('low confidence with one period (no completed cycles)', () {
      final now = DateTime(2026, 6, 1);
      final svc = PredictionService(clock: () => now);
      final logs = consecutiveFlow(DateTime(2026, 5, 10), 4);

      final p = svc.predictNextPeriodWindow(logs);

      expect(p.confidence, PredictionConfidence.low);
      // last start (May 10) + default 28 days = June 7
      expect(
        p.predictedStartMin,
        DateTime(2026, 5, 10).add(const Duration(days: 27)),
      );
      expect(
        p.predictedStartMax,
        DateTime(2026, 5, 10).add(const Duration(days: 32)),
      );
    });

    test('medium confidence with three periods averaging 30 days', () {
      final now = DateTime(2026, 7, 1);
      final svc = PredictionService(clock: () => now);
      final logs = [
        ...consecutiveFlow(DateTime(2026, 4, 10), 4),
        ...consecutiveFlow(DateTime(2026, 5, 10), 4), // +30
        ...consecutiveFlow(DateTime(2026, 6, 9), 4), // +30
      ];

      final p = svc.predictNextPeriodWindow(logs);

      expect(p.confidence, PredictionConfidence.medium);
      // last start (Jun 9) + 30 days = July 9
      expect(p.predictedStartMin, DateTime(2026, 7, 8));
      expect(p.predictedStartMax, DateTime(2026, 7, 13));
    });

    test('high confidence with five completed cycles', () {
      final now = DateTime(2026, 6, 1);
      final svc = PredictionService(clock: () => now);
      final logs = [
        for (var i = 0; i < 6; i++)
          ...consecutiveFlow(
            DateTime(2026, 1, 1).add(Duration(days: 28 * i)),
            4,
          ),
      ];

      final p = svc.predictNextPeriodWindow(logs);

      expect(p.confidence, PredictionConfidence.high);
    });
  });
}
