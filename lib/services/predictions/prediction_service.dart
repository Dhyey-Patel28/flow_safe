import 'dart:math' as math;

import '../../data/local_db/date_utils_local.dart';
import '../../data/models/cycle_day_log.dart';
import '../../data/models/cycle_prediction.dart';
import 'cycle_stats_service.dart';
import 'population_model.dart';

/// Estimates the next period window on the device. Predictions never leave
/// it.
///
/// With one logged period and no completed cycle, the window comes from the
/// built-in [PopulationCycleModel] alone ([PopulationEstimate]). Otherwise:
///
/// 1. Take up to [maxCyclesUsed] of the most recent cycle lengths,
///    ignoring gaps shorter than [minPlausibleCycleDays] (almost always two
///    bleeds inside one cycle, not two cycles) and gaps longer than
///    [maxPlausibleCycleDays] (almost always unlogged periods).
/// 2. The centre of the window is last period start + the **median** length.
///    With only one or two cycles, the median is blended with the population
///    model so one unusual cycle can't pull the estimate far.
/// 3. The window's half-width is the larger of
///    - how far the person's own cycles have strayed from the median (the
///      largest deviation, or the 80th-percentile deviation once there are
///      5+ cycles so a single forgotten period does not blow the window
///      up), and
///    - a minimum that shrinks as history grows (fewer cycles means less
///      certainty, so a wider window).
///
/// Irregular cycles therefore get wide, honest windows rather than a
/// confident single date.
class PredictionService {
  PredictionService({
    CycleStatsService? stats,
    PopulationCycleModel model = PopulationCycleModel.v1,
    DateTime Function()? clock,
  }) : _stats = stats ?? const CycleStatsService(),
       _model = model,
       _clock = clock ?? DateTime.now;

  final CycleStatsService _stats;
  final PopulationCycleModel _model;
  final DateTime Function() _clock;

  /// Below this many cycles the window centre leans on the population model.
  static const blendBelowCycles = 3;

  static const maxCyclesUsed = 12;

  /// A gap between period starts longer than this is far more likely to be
  /// months of unlogged periods than one real cycle, so it is left out of
  /// the estimate instead of stretching it. (Real cycles this long are rare;
  /// if one is yours, logging each period keeps the estimate accurate.)
  static const maxPlausibleCycleDays = 120;
  static const minPlausibleCycleDays = CycleStatsService.minCountedCycleDays;

  /// Minimum half-width by number of cycles used.
  static int minHalfWidthFor(int cycles) {
    if (cycles <= 1) return 5;
    if (cycles == 2) return 4;
    if (cycles <= 4) return 3;
    return 2;
  }

  PredictionOutcome predict(List<CycleDayLog> history) {
    final today = DateUtilsLocal.dateOnly(_clock());
    final starts = _stats.countedStartDates(history);
    if (starts.isEmpty) return const NoPeriodsLogged();

    final lastStart = starts.last;
    // Bleeding logged soon after the last counted start may or may not be a
    // new period. The estimate stays anchored on the counted start and says
    // so, rather than restarting from an ambiguous day.
    final uncounted = _stats.uncountedStarts(history);
    final recentStartNotCounted =
        uncounted.isNotEmpty && uncounted.last.start.isAfter(lastStart);
    final allLengths = [
      for (final l in _stats.countedCycleLengths(history))
        if (l <= maxPlausibleCycleDays) l,
    ];
    if (allLengths.isEmpty) {
      final halfWidth = _model.populationHalfWidthDays;
      final centre = DateUtilsLocal.addDays(
        lastStart,
        _model.meanCycleDays.round(),
      );
      final windowStart = DateUtilsLocal.addDays(centre, -halfWidth);
      final windowEnd = DateUtilsLocal.addDays(centre, halfWidth);
      return PopulationEstimate(
        windowStart: windowStart,
        windowEnd: windowEnd,
        lastPeriodStart: lastStart,
        typicalCycleDays: _model.meanCycleDays,
        halfWidthDays: halfWidth,
        timing: _timing(today, windowStart, windowEnd),
        recentStartNotCounted: recentStartNotCounted,
      );
    }

    final lengths = allLengths.length > maxCyclesUsed
        ? allLengths.sublist(allLengths.length - maxCyclesUsed)
        : allLengths;
    final median = CycleStatsService.median(lengths)!;
    final deviations = [for (final l in lengths) (l - median).abs()]..sort();
    final observed = lengths.length >= 5
        ? deviations[(0.8 * deviations.length).ceil() - 1]
        : deviations.last;
    final centreDays = lengths.length < blendBelowCycles
        ? _model.blendedCycleDays(median, lengths.length)
        : median;
    // While blending, the window also reaches the person's own median, so
    // one unusual cycle isn't hidden behind a narrow, typical-looking range.
    final halfWidth = [
      minHalfWidthFor(lengths.length),
      observed.ceil(),
      (median - centreDays).abs().ceil(),
    ].reduce(math.max);
    final centre = DateUtilsLocal.addDays(lastStart, centreDays.round());
    // A wide window must never reach back before a plausible next start.
    final earliest = DateUtilsLocal.addDays(lastStart, minPlausibleCycleDays);
    final rawStart = DateUtilsLocal.addDays(centre, -halfWidth);
    final windowStart = rawStart.isBefore(earliest) ? earliest : rawStart;
    final windowEnd = DateUtilsLocal.addDays(centre, halfWidth);
    final timing = _timing(today, windowStart, windowEnd);
    // Judged against the window as shown, in whole days.
    final lo = DateUtilsLocal.daysBetween(lastStart, windowStart);
    final hi = DateUtilsLocal.daysBetween(lastStart, windowEnd);
    final outside = lengths.where((l) => l < lo || l > hi).length;

    return CyclePrediction(
      windowStart: windowStart,
      windowEnd: windowEnd,
      lastPeriodStart: lastStart,
      typicalCycleDays: median,
      centreCycleDays: centreDays.round(),
      halfWidthDays: halfWidth,
      cyclesUsed: lengths.length,
      cyclesOutsideWindow: outside,
      confidence: recentStartNotCounted
          ? PredictionConfidence.low
          : _confidence(lengths.length, halfWidth, outside),
      recentStartNotCounted: recentStartNotCounted,
      timing: timing,
    );
  }

  static PredictionTiming _timing(
    DateTime today,
    DateTime start,
    DateTime end,
  ) {
    if (today.isBefore(start)) return PredictionTiming.upcoming;
    if (today.isAfter(end)) return PredictionTiming.pastWindow;
    return PredictionTiming.withinWindow;
  }

  /// A heuristic, not a measured accuracy. It reflects how much history
  /// there is and how regular it is: many cycles that vary a lot are still
  /// low, and any cycle outside the window rules out the top level.
  static PredictionConfidence _confidence(
    int cycles,
    int halfWidth,
    int outside,
  ) {
    if (cycles < 3 || halfWidth >= 7) return PredictionConfidence.low;
    if (cycles >= 6 && halfWidth <= 3 && outside == 0) {
      return PredictionConfidence.high;
    }
    return PredictionConfidence.medium;
  }
}
