import '../../data/local_db/date_utils_local.dart';
import '../../data/models/cycle_day_log.dart';
import 'cycle_stats_service.dart';
import 'prediction_service.dart';

/// A long stretch between two logged period starts. It may be a real long
/// cycle, or a period that was never logged.
class HistoryGap {
  const HistoryGap({
    required this.from,
    required this.to,
    required this.days,
    required this.excludedFromEstimates,
  });

  final DateTime from;
  final DateTime to;
  final int days;

  /// True when the gap is long enough that estimates ignore it.
  final bool excludedFromEstimates;
}

class HistoryReviewService {
  const HistoryReviewService({CycleStatsService? stats})
    : _stats = stats ?? const CycleStatsService();

  final CycleStatsService _stats;

  /// Gaps over [thresholdDays] between consecutive counted period starts,
  /// most recent first.
  List<HistoryGap> gaps(List<CycleDayLog> logs, {int thresholdDays = 60}) {
    final starts = _stats.countedStartDates(logs);
    final out = <HistoryGap>[];
    for (var i = 1; i < starts.length; i++) {
      final days = DateUtilsLocal.daysBetween(starts[i - 1], starts[i]);
      if (days > thresholdDays) {
        out.add(
          HistoryGap(
            from: starts[i - 1],
            to: starts[i],
            days: days,
            excludedFromEstimates:
                days > PredictionService.maxPlausibleCycleDays,
          ),
        );
      }
    }
    return out.reversed.toList();
  }
}
