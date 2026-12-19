import '../../data/local_db/date_utils_local.dart';
import '../../data/models/cycle_day_log.dart';
import '../../data/models/flow_level.dart';
import '../../data/models/symptom_log.dart';
import '../../data/models/symptoms.dart';
import 'cycle_stats_service.dart';

enum PatternKind { heavyDay, painDay, symptomBeforePeriod }

/// Something that repeated across the person's own periods. Always counts
/// real entries: a day left unlogged is never treated as "it didn't happen".
class PersonalPattern {
  const PersonalPattern({
    required this.kind,
    required this.headline,
    required this.evidence,
    required this.hits,
    required this.observed,
    this.dayOfPeriod,
    this.symptomId,
  });

  final PatternKind kind;
  final String headline;
  final String evidence;

  /// Periods where it happened, out of [observed] periods that had a
  /// relevant entry.
  final int hits;
  final int observed;

  /// 1 = first day of the period. For [PatternKind.heavyDay] and painDay.
  final int? dayOfPeriod;
  final String? symptomId;
}

/// Finds repeating patterns in a person's own history and nothing else.
/// Deterministic and explainable: no model, no outside data, no medical
/// claims. Needs at least [minPeriods] finished periods and at least
/// [minHits] repeats before it says anything.
class PersonalPatternsService {
  const PersonalPatternsService({CycleStatsService? stats})
    : _stats = stats ?? const CycleStatsService();

  final CycleStatsService _stats;

  static const minPeriods = 3;
  static const minHits = 3;
  static const minShare = 0.6;
  static const painThreshold = 6;
  static const _daysBefore = 3;

  List<PersonalPattern> analyze(
    List<CycleDayLog> logs,
    List<SymptomLog> symptoms, {
    DateTime? today,
  }) {
    final now = DateUtilsLocal.dateOnly(today ?? DateTime.now());
    final periods = [
      for (final p in _stats.countedPeriods(logs, today: now))
        if (!p.mayBeOngoing) p,
    ];
    // Only the most recent periods describe the person now.
    final recent = periods.length > 8
        ? periods.sublist(periods.length - 8)
        : periods;
    if (recent.length < minPeriods) return const [];

    final byDay = {for (final l in logs) DateUtilsLocal.dayNumber(l.date): l};
    final out = <PersonalPattern>[];

    // Heavy flow / pain by day of the period (first three days).
    for (var d = 1; d <= 3; d++) {
      var observed = 0;
      var heavy = 0;
      var painful = 0;
      var painObserved = 0;
      for (final p in recent) {
        final dayNum = DateUtilsLocal.dayNumber(p.start) + d - 1;
        // Only days inside the period itself describe the period.
        if (dayNum > DateUtilsLocal.dayNumber(p.lastBleedingDay)) continue;
        final log = byDay[dayNum];
        if (log == null) continue;
        if (log.flowLevel != null) {
          observed++;
          if (log.flowLevel!.index >= FlowLevel.heavy.index) heavy++;
        }
        if (log.painLevel != null) {
          painObserved++;
          if (log.painLevel! >= painThreshold) painful++;
        }
      }
      if (_enough(heavy, observed)) {
        out.add(
          PersonalPattern(
            kind: PatternKind.heavyDay,
            dayOfPeriod: d,
            hits: heavy,
            observed: observed,
            headline: 'Flow is often heavy on day $d',
            evidence:
                'You logged heavy or very heavy flow on day $d in $heavy of '
                'the $observed recent periods where you logged that day.',
          ),
        );
      }
      if (_enough(painful, painObserved)) {
        out.add(
          PersonalPattern(
            kind: PatternKind.painDay,
            dayOfPeriod: d,
            hits: painful,
            observed: painObserved,
            headline: 'Pain is often $painThreshold or more on day $d',
            evidence:
                'You logged pain of $painThreshold or more on day $d in '
                '$painful of the $painObserved recent periods where you '
                'logged pain that day.',
          ),
        );
      }
    }

    // Symptoms in the days just before a period starts.
    final symptomDays = <String, Set<int>>{};
    for (final s in symptoms) {
      symptomDays
          .putIfAbsent(s.symptomId, () => {})
          .add(DateUtilsLocal.dayNumber(s.date));
    }
    // A lead-up only counts as observed if some symptom was logged in it:
    // a note or flow entry says nothing about symptoms either way.
    final windows = <int>[]; // start day numbers of periods with lead-up logs
    for (final p in recent) {
      final start = DateUtilsLocal.dayNumber(p.start);
      final hasAny = [
        for (var k = 1; k <= _daysBefore; k++) start - k,
      ].any((n) => symptomDays.values.any((s) => s.contains(n)));
      if (hasAny) windows.add(start);
    }
    for (final e in symptomDays.entries) {
      final hits = [
        for (final start in windows)
          if ([
            for (var k = 1; k <= _daysBefore; k++) start - k,
          ].any(e.value.contains))
            start,
      ].length;
      if (_enough(hits, windows.length)) {
        final name = (SymptomKind.byId(e.key)?.label ?? e.key).toLowerCase();
        out.add(
          PersonalPattern(
            kind: PatternKind.symptomBeforePeriod,
            symptomId: e.key,
            hits: hits,
            observed: windows.length,
            headline: 'You often log $name just before a period',
            evidence:
                'You logged $name in the $_daysBefore days before a period '
                'started in $hits of the ${windows.length} recent periods '
                'where you logged any symptom in that time.',
          ),
        );
      }
    }
    return out;
  }

  static bool _enough(int hits, int observed) =>
      observed >= minPeriods && hits >= minHits && hits / observed >= minShare;
}

/// One gentle, practical suggestion for today, or null.
class Recommendation {
  const Recommendation(this.text, this.because);

  final String text;

  /// Plain-words evidence for the suggestion.
  final String because;
}

class RecommendationService {
  const RecommendationService();

  /// [cycleDay] is 1 on the first day of the current period. [nextStartIn]
  /// is days until the earliest day of the estimated window, when there is
  /// an estimate that has not started yet.
  Recommendation? forToday({
    required List<PersonalPattern> patterns,
    int? cycleDay,
    bool periodInProgress = false,
    int? nextStartIn,
  }) {
    if (patterns.isEmpty) return null;
    if (periodInProgress && cycleDay != null) {
      for (final p in patterns) {
        if (p.kind == PatternKind.heavyDay && p.dayOfPeriod == cycleDay + 1) {
          return Recommendation(
            'Tomorrow has often been a heavy day for you. You might want supplies '
            'close by.',
            p.evidence,
          );
        }
      }
      for (final p in patterns) {
        if (p.kind == PatternKind.painDay && p.dayOfPeriod == cycleDay + 1) {
          return Recommendation(
            'Pain has often been ${PersonalPatternsService.painThreshold} or '
            'more on this day of your period. Plan a gentler day if you can.',
            p.evidence,
          );
        }
      }
    }
    if (!periodInProgress && nextStartIn != null && nextStartIn <= 3) {
      for (final p in patterns) {
        if (p.kind == PatternKind.symptomBeforePeriod) {
          return Recommendation(
            'Your estimated window starts soon, and you often log '
            '${(SymptomKind.byId(p.symptomId!)?.label ?? 'a symptom').toLowerCase()} '
            'around now.',
            p.evidence,
          );
        }
      }
    }
    return null;
  }
}
