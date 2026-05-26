import '../../data/local_db/date_utils_local.dart';
import '../../data/models/cycle_day_log.dart';
import '../../data/models/cycle_prediction.dart';
import '../../data/models/flow_level.dart';

/// Pure, deterministic statistics computed from a user's logged history.
/// No I/O — every method takes the logs it needs as a parameter.
class CycleStatsService {
  const CycleStatsService();

  /// First day of each detected period. A new period starts whenever a
  /// flowing day is preceded by a gap of 2+ days from the previous flowing
  /// day. Logs are normalized to date-only and sorted ascending.
  List<DateTime> periodStartDates(List<CycleDayLog> logs) {
    final flowingDates = <DateTime>{
      for (final l in logs)
        if (l.flowLevel != FlowLevel.none) DateUtilsLocal.dateOnly(l.date),
    };
    if (flowingDates.isEmpty) return const [];

    final sorted = flowingDates.toList()..sort();
    final starts = <DateTime>[sorted.first];
    for (var i = 1; i < sorted.length; i++) {
      final gap = sorted[i].difference(sorted[i - 1]).inDays;
      if (gap >= 2) starts.add(sorted[i]);
    }
    return starts;
  }

  /// Number-of-days gaps between consecutive period start dates.
  List<int> cycleLengths(List<CycleDayLog> logs) {
    final starts = periodStartDates(logs);
    if (starts.length < 2) return const [];
    return [
      for (var i = 1; i < starts.length; i++)
        starts[i].difference(starts[i - 1]).inDays,
    ];
  }

  /// Average cycle length in days, or `null` if fewer than 2 periods are
  /// available.
  double? averageCycleLength(List<CycleDayLog> logs) {
    final lengths = cycleLengths(logs);
    if (lengths.isEmpty) return null;
    return lengths.reduce((a, b) => a + b) / lengths.length;
  }

  /// Number of consecutive flowing days for each detected period. The
  /// trailing (in-progress) period is included.
  List<int> periodDurations(List<CycleDayLog> logs) {
    final starts = periodStartDates(logs);
    if (starts.isEmpty) return const [];
    final flowingDates = <DateTime>{
      for (final l in logs)
        if (l.flowLevel != FlowLevel.none) DateUtilsLocal.dateOnly(l.date),
    };

    final durations = <int>[];
    for (final start in starts) {
      var d = start;
      var len = 0;
      while (flowingDates.contains(d)) {
        len += 1;
        d = d.add(const Duration(days: 1));
      }
      durations.add(len);
    }
    return durations;
  }

  /// Average period duration in days, or `null` if there are no logs.
  double? averagePeriodDuration(List<CycleDayLog> logs) {
    final durations = periodDurations(logs);
    if (durations.isEmpty) return null;
    return durations.reduce((a, b) => a + b) / durations.length;
  }

  /// Confidence bucket based on how many completed cycles we have history for.
  /// `<2` cycles → low, `2–4` → medium, `>=5` → high.
  PredictionConfidence confidenceFor(int completedCycles) {
    if (completedCycles >= 5) return PredictionConfidence.high;
    if (completedCycles >= 2) return PredictionConfidence.medium;
    return PredictionConfidence.low;
  }
}
