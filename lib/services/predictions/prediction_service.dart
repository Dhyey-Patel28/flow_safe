import '../../data/models/cycle_day_log.dart';
import '../../data/models/cycle_prediction.dart';
import 'cycle_stats_service.dart';

/// Computes the predicted window for the next period from local history only.
/// Predictions never leave the device.
class PredictionService {
  PredictionService({CycleStatsService? stats, DateTime Function()? clock})
    : _stats = stats ?? const CycleStatsService(),
      _clock = clock ?? DateTime.now;

  final CycleStatsService _stats;
  final DateTime Function() _clock;

  /// Default cycle length when the user has not logged enough history yet.
  static const int _defaultCycleLength = 28;

  /// Window padding around the predicted next start date.
  static const int _daysBeforeStart = 1;
  static const int _daysAfterStart = 4;

  CyclePrediction predictNextPeriodWindow(List<CycleDayLog> history) {
    final now = _clock();
    final starts = _stats.periodStartDates(history);

    if (starts.isEmpty) {
      final base = now.add(const Duration(days: _defaultCycleLength));
      return CyclePrediction(
        predictedStartMin: base.subtract(
          const Duration(days: _daysBeforeStart),
        ),
        predictedStartMax: base.add(const Duration(days: _daysAfterStart)),
        confidence: PredictionConfidence.low,
        explanation:
            'Log a few cycles to enable a personalized prediction. This is a default 28-day estimate.',
        generatedAt: now,
      );
    }

    final avg =
        _stats.averageCycleLength(history) ?? _defaultCycleLength.toDouble();
    final lastStart = starts.last;
    final nextStart = lastStart.add(Duration(days: avg.round()));

    final completedCycles = _stats.cycleLengths(history).length;

    return CyclePrediction(
      predictedStartMin: nextStart.subtract(
        const Duration(days: _daysBeforeStart),
      ),
      predictedStartMax: nextStart.add(const Duration(days: _daysAfterStart)),
      confidence: _stats.confidenceFor(completedCycles),
      explanation:
          'Based on your last ${completedCycles == 0 ? 1 : completedCycles + 1} period(s), '
          'average cycle length ${avg.toStringAsFixed(1)} days.',
      generatedAt: now,
    );
  }
}
