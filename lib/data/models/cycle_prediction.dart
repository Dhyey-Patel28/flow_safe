/// Result of trying to estimate the next period. Without any logged period
/// FlowSafe gives no estimate at all, and an estimate that rests on
/// published research rather than the person's own cycles is a separate
/// type, so the UI can never present it as personal.
sealed class PredictionOutcome {
  const PredictionOutcome();
}

/// No period has been logged yet.
class NoPeriodsLogged extends PredictionOutcome {
  const NoPeriodsLogged();
}

/// Exactly one period is logged, so there is no personal cycle length yet.
/// The window comes from FlowSafe's built-in population model alone and is
/// deliberately wide.
class PopulationEstimate extends PredictionOutcome {
  const PopulationEstimate({
    required this.windowStart,
    required this.windowEnd,
    required this.lastPeriodStart,
    required this.typicalCycleDays,
    required this.halfWidthDays,
    required this.timing,
    this.recentStartNotCounted = false,
  });

  final DateTime windowStart;
  final DateTime windowEnd;
  final DateTime lastPeriodStart;

  /// The population average the window is centred on.
  final double typicalCycleDays;
  final int halfWidthDays;
  final PredictionTiming timing;

  /// Bleeding was logged less than 10 days after [lastPeriodStart]; it is
  /// not counted as a new period.
  final bool recentStartNotCounted;
}

/// A window estimated from the person's own completed cycles.
class CyclePrediction extends PredictionOutcome {
  const CyclePrediction({
    required this.windowStart,
    required this.windowEnd,
    required this.lastPeriodStart,
    required this.typicalCycleDays,
    required this.centreCycleDays,
    required this.halfWidthDays,
    required this.cyclesUsed,
    this.cyclesOutsideWindow = 0,
    required this.confidence,
    required this.timing,
    this.recentStartNotCounted = false,
  });

  /// Earliest and latest likely first day of the next period (inclusive).
  final DateTime windowStart;
  final DateTime windowEnd;

  final DateTime lastPeriodStart;

  /// Median of the recent cycle lengths used.
  final double typicalCycleDays;

  /// How many of the cycles used fell outside the window's range (for
  /// example one very long cycle after a missed log).
  final int cyclesOutsideWindow;

  /// Days from the last period start to the window's centre. Equal to the
  /// rounded median unless the population model was blended in.
  final int centreCycleDays;

  /// How far either side of the typical day the window reaches.
  final int halfWidthDays;

  final int cyclesUsed;
  final PredictionConfidence confidence;

  /// Bleeding was logged less than 10 days after [lastPeriodStart]; it is
  /// not counted as a new period, and the estimate is labelled very rough.
  final bool recentStartNotCounted;

  /// Where today falls relative to the window.
  final PredictionTiming timing;

  /// With only one or two cycles, the window's centre also leans on the
  /// built-in population model, so a single unusual cycle can't pull it far.
  bool get leansOnPopulationModel => cyclesUsed < 3;
}

enum PredictionTiming {
  /// The window has not started yet.
  upcoming,

  /// Today is inside the window.
  withinWindow,

  /// The window has passed without a new period being logged. Cycles vary,
  /// so this is reported calmly, never as "late".
  pastWindow,
}

enum PredictionConfidence {
  low,
  medium,
  high;

  /// How rough the estimate is, in words that don't promise accuracy.
  /// The levels are a heuristic from the number of cycles and how much
  /// they varied, not a measured accuracy.
  String get label {
    switch (this) {
      case PredictionConfidence.low:
        return 'Very rough';
      case PredictionConfidence.medium:
        return 'Rough';
      case PredictionConfidence.high:
        return 'Steadier';
    }
  }
}
