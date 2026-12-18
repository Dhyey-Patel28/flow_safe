import 'dart:math' as math;

/// FlowSafe's built-in cycle model. Its numbers are assumptions informed by
/// published research on large cohorts, not fitted values, and its accuracy
/// is unvalidated. It ships inside the app, runs entirely on the
/// device, never downloads or uploads anything, and stores nothing.
///
/// It is a two-level (hierarchical) normal model:
///
/// * each person has their own typical cycle length, which varies between
///   people around [meanCycleDays] with spread [betweenPersonSd];
/// * one person's cycles vary around their own typical length with spread
///   [withinPersonSd].
///
/// With no personal cycles yet, the model gives a wide, population-based
/// window. As cycles are logged, the person's own history quickly outweighs
/// it (see [personalWeight]). Sources and the reasoning behind each number
/// are in `docs/cycle-model.md`.
class PopulationCycleModel {
  const PopulationCycleModel({
    required this.version,
    required this.meanCycleDays,
    required this.betweenPersonSd,
    required this.withinPersonSd,
  });

  /// Mean from Bull et al. 2019 (29.3 days, ovulatory cycles), Li et al.
  /// 2023 (28.7) and Fehring et al. 2006 (28.9). Both spreads are working
  /// assumptions; see `docs/cycle-model.md`.
  static const v1 = PopulationCycleModel(
    version: '1 (December 2026)',
    meanCycleDays: 29,
    betweenPersonSd: 4,
    withinPersonSd: 3,
  );

  /// Two-sided 80% interval of a normal distribution.
  static const z80 = 1.2816;

  final String version;
  final double meanCycleDays;
  final double betweenPersonSd;
  final double withinPersonSd;

  /// How much the person's own average counts, from 0 (no cycles) towards
  /// 1, after [cycles] logged cycles.
  double personalWeight(int cycles) {
    if (cycles <= 0) return 0;
    final prior = 1 / (betweenPersonSd * betweenPersonSd);
    final personal = cycles / (withinPersonSd * withinPersonSd);
    return personal / (prior + personal);
  }

  /// The model's best estimate of this person's typical cycle length.
  double blendedCycleDays(double personalTypical, int cycles) {
    final w = personalWeight(cycles);
    return w * personalTypical + (1 - w) * meanCycleDays;
  }

  /// Days either side of [meanCycleDays] for someone the model knows
  /// nothing about yet: the 80% interval of the assumed normal model,
  /// rounded up. Real coverage is unmeasured.
  int get populationHalfWidthDays =>
      (z80 *
              math.sqrt(
                betweenPersonSd * betweenPersonSd +
                    withinPersonSd * withinPersonSd,
              ))
          .ceil();
}

/// Ranges from the FIGO 2018 menstrual guidelines (Munro et al., Int J
/// Gynaecol Obstet 2018;143:393–408), used for gentle on-device notes. They
/// describe typical ranges, not a diagnosis.
abstract final class TypicalRanges {
  static const shortestCycleDays = 24;
  static const longestCycleDays = 38;

  /// FIGO uses 7 days for ages 26–41 and 9 days otherwise. FlowSafe doesn't
  /// ask for age, so it uses the wider limit and never over-flags.
  static const cycleVariationDays = 9;
}
