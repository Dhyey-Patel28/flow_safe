import '../../data/local_db/date_utils_local.dart';
import '../../data/models/cycle_day_log.dart';
import '../../data/models/cycle_prediction.dart';
import 'cycle_stats_service.dart';
import 'prediction_service.dart';

/// How past estimates compare with what actually happened, for one person.
class TrackRecord {
  const TrackRecord({
    required this.evaluated,
    required this.hits,
    required this.meanAbsoluteErrorDays,
  });

  /// Periods that FlowSafe could have estimated beforehand and that have
  /// since started.
  final int evaluated;

  /// How many of them started inside the window FlowSafe would have shown.
  final int hits;

  /// Average distance, in days, between the real start and the middle of the
  /// window that would have been shown. Null when nothing was evaluated.
  final double? meanAbsoluteErrorDays;

  int get misses => evaluated - hits;
}

/// Replays a person's own history: for each period start that FlowSafe
/// counts, it asks what the estimate would have been using only what was
/// logged up to the previous start, then compares it with the real start.
///
/// It uses only logs already on the phone and produces a plain count. It
/// makes no claim about how the next estimate will do, and it knows nothing
/// about anyone else, so it stays honest for people the built-in prior fits
/// poorly (very long or irregular cycles, for example): the person simply
/// sees a lower hit count.
class TrackRecordService {
  const TrackRecordService({
    CycleStatsService stats = const CycleStatsService(),
  }) : _stats = stats;

  final CycleStatsService _stats;

  /// Needed before a track record is worth showing.
  static const minEvaluatedToShow = 3;

  /// Only the most recent comparisons count, so a very old change in
  /// someone's cycles does not hide how things are going now.
  static const maxEvaluated = 12;

  TrackRecord evaluate(List<CycleDayLog> history) {
    final starts = _stats.countedStartDates(history);
    if (starts.length < 2) {
      return const TrackRecord(
        evaluated: 0,
        hits: 0,
        meanAbsoluteErrorDays: null,
      );
    }
    final firstIndex = starts.length - 1 > maxEvaluated
        ? starts.length - 1 - maxEvaluated
        : 0;
    var evaluated = 0;
    var hits = 0;
    var errorSum = 0.0;
    for (var i = firstIndex; i < starts.length - 1; i++) {
      final asOf = starts[i];
      final actual = starts[i + 1];
      // Calendar-day numbers, not instants, so a time-zone change can't
      // shift which entries count as known on a given date.
      final asOfDay = DateUtilsLocal.dayNumber(asOf);
      final known = [
        for (final l in history)
          if (DateUtilsLocal.dayNumber(l.date) <= asOfDay) l,
      ];
      final outcome = PredictionService(
        stats: _stats,
        clock: () => asOf,
      ).predict(known);
      final (DateTime, DateTime)? window = switch (outcome) {
        CyclePrediction(:final windowStart, :final windowEnd) => (
          windowStart,
          windowEnd,
        ),
        PopulationEstimate(:final windowStart, :final windowEnd) => (
          windowStart,
          windowEnd,
        ),
        _ => null,
      };
      if (window == null) continue;
      final (from, to) = window;
      evaluated++;
      final actualDay = DateUtilsLocal.dayNumber(actual);
      if (actualDay >= DateUtilsLocal.dayNumber(from) &&
          actualDay <= DateUtilsLocal.dayNumber(to)) {
        hits++;
      }
      final middle =
          DateUtilsLocal.dayNumber(from) +
          (DateUtilsLocal.dayNumber(to) - DateUtilsLocal.dayNumber(from)) / 2;
      errorSum += (DateUtilsLocal.dayNumber(actual) - middle).abs();
    }
    return TrackRecord(
      evaluated: evaluated,
      hits: hits,
      meanAbsoluteErrorDays: evaluated == 0 ? null : errorSum / evaluated,
    );
  }
}
