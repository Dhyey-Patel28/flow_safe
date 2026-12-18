import 'dart:math' as math;

import '../../data/local_db/date_utils_local.dart';
import '../../data/models/cycle_day_log.dart';
import '../../data/models/flow_level.dart';

/// One detected period: a run of bleeding days, possibly with short gaps
/// where nothing was logged.
class PeriodEpisode {
  const PeriodEpisode({
    required this.start,
    required this.lastBleedingDay,
    required this.mayBeOngoing,
  });

  /// First day of light-or-heavier flow (cycle day 1).
  final DateTime start;

  /// Last day of light-or-heavier flow seen so far.
  final DateTime lastBleedingDay;

  /// True when the period might still be continuing, so its length is not
  /// final yet.
  final bool mayBeOngoing;

  int get lengthDays => DateUtilsLocal.daysBetween(start, lastBleedingDay) + 1;
}

/// Pure, deterministic statistics computed from a person's own logs.
/// No I/O: every method takes the logs it needs as a parameter.
///
/// How periods are detected:
///
/// * Only light, medium, heavy and very heavy days count as bleeding.
///   Spotting is recorded and shown but never starts a period on its own,
///   because spotting between periods is common.
/// * An unlogged day is unknown, not "no flow". Two bleeding days stay in
///   the same period unless there is evidence of a break:
///   - at least [minDryRunToSplit] consecutive days logged as "No flow"
///     between them, or
///   - bridging the unlogged gap would make the period longer than
///     [maxPeriodSpanDays]. Days that are all logged as bleeding are never
///     split, however long the period is.
///
/// So forgetting to log the middle of a period no longer invents an extra
/// cycle, and a genuinely new period is still separated even with sparse
/// logging.
class CycleStatsService {
  const CycleStatsService();

  /// A period start less than this many days after the previous counted
  /// start can't be told apart from a gap in logging, so it isn't counted
  /// as a new cycle anywhere (cycle day, statistics, estimates, notes).
  static const minCountedCycleDays = 10;

  /// Consecutive "No flow" days that prove a period ended.
  static const minDryRunToSplit = 2;

  /// Longest span (first to last bleeding day) one period may be stretched
  /// to across unlogged days. Bleeding longer than 8 days is already
  /// considered prolonged, so 10 leaves room for imperfect logging.
  static const maxPeriodSpanDays = 10;

  /// A just-logged period may still continue for this many days.
  static const _ongoingGraceDays = 2;

  /// Detected periods in ascending order. [today] (default: now) is only
  /// used to decide whether the latest period may still be ongoing.
  List<PeriodEpisode> periods(List<CycleDayLog> logs, {DateTime? today}) {
    final byDay = <int, FlowLevel>{
      for (final l in logs)
        if (l.flowLevel != null) DateUtilsLocal.dayNumber(l.date): l.flowLevel!,
    };
    final bleeding =
        byDay.entries
            .where((e) => e.value.isBleeding)
            .map((e) => e.key)
            .toList()
          ..sort();
    if (bleeding.isEmpty) return const [];

    bool isDry(int day) => byDay[day] == FlowLevel.none;

    int longestDryRun(int fromExclusive, int toExclusive) {
      var longest = 0;
      var run = 0;
      for (var d = fromExclusive + 1; d < toExclusive; d++) {
        run = isDry(d) ? run + 1 : 0;
        longest = math.max(longest, run);
      }
      return longest;
    }

    final spans = <(int, int)>[];
    var start = bleeding.first;
    var last = bleeding.first;
    for (final day in bleeding.skip(1)) {
      // Consecutive bleeding days always continue the period, however long
      // it lasts. The span limit only decides whether to bridge a gap.
      final hasGap = day - last > 1;
      final split =
          hasGap &&
          (longestDryRun(last, day) >= minDryRunToSplit ||
              day - start + 1 > maxPeriodSpanDays);
      if (split) {
        spans.add((start, last));
        start = day;
      }
      last = day;
    }
    spans.add((start, last));

    final todayNum = DateUtilsLocal.dayNumber(today ?? DateTime.now());
    final endedByDryDay = byDay.entries.any(
      (e) =>
          e.key > spans.last.$2 &&
          e.key <= todayNum &&
          e.value == FlowLevel.none,
    );

    return [
      for (var i = 0; i < spans.length; i++)
        PeriodEpisode(
          start: DateUtilsLocal.fromDayNumber(spans[i].$1),
          lastBleedingDay: DateUtilsLocal.fromDayNumber(spans[i].$2),
          mayBeOngoing:
              i == spans.length - 1 &&
              !endedByDryDay &&
              todayNum - spans[i].$2 <= _ongoingGraceDays,
        ),
    ];
  }

  /// First day of each detected period.
  List<DateTime> periodStartDates(List<CycleDayLog> logs) => [
    for (final p in periods(logs)) p.start,
  ];

  /// Period starts FlowSafe counts as new cycles: each at least
  /// [minCountedCycleDays] after the previous counted start.
  List<DateTime> countedStartDates(List<CycleDayLog> logs) {
    final counted = <DateTime>[];
    for (final s in periodStartDates(logs)) {
      if (counted.isEmpty ||
          DateUtilsLocal.daysBetween(counted.last, s) >= minCountedCycleDays) {
        counted.add(s);
      }
    }
    return counted;
  }

  /// Days between counted starts, oldest first.
  List<int> countedCycleLengths(List<CycleDayLog> logs) {
    final starts = countedStartDates(logs);
    return [
      for (var i = 1; i < starts.length; i++)
        DateUtilsLocal.daysBetween(starts[i - 1], starts[i]),
    ];
  }

  /// Starts that were not counted, with the days since the counted start
  /// before them.
  List<({DateTime start, int daysAfter})> uncountedStarts(
    List<CycleDayLog> logs,
  ) {
    final result = <({DateTime start, int daysAfter})>[];
    DateTime? last;
    for (final s in periodStartDates(logs)) {
      final gap = last == null ? null : DateUtilsLocal.daysBetween(last, s);
      if (gap != null && gap < minCountedCycleDays) {
        result.add((start: s, daysAfter: gap));
      } else {
        last = s;
      }
    }
    return result;
  }

  /// Days between consecutive period starts, oldest first.
  List<int> cycleLengths(List<CycleDayLog> logs) {
    final starts = periodStartDates(logs);
    return [
      for (var i = 1; i < starts.length; i++)
        DateUtilsLocal.daysBetween(starts[i - 1], starts[i]),
    ];
  }

  /// Lengths of periods that have finished (an ongoing one is excluded so a
  /// period in progress does not drag the typical length down).
  /// Periods FlowSafe counts: those starting at a counted start (see
  /// [countedStartDates]). Bleeding that starts less than
  /// [minCountedCycleDays] after a counted start is left out, so period
  /// counts and lengths agree with the cycle day and estimates.
  List<PeriodEpisode> countedPeriods(
    List<CycleDayLog> logs, {
    DateTime? today,
  }) {
    final counted = <PeriodEpisode>[];
    for (final p in periods(logs, today: today)) {
      if (counted.isEmpty ||
          DateUtilsLocal.daysBetween(counted.last.start, p.start) >=
              minCountedCycleDays) {
        counted.add(p);
      }
    }
    return counted;
  }

  /// Lengths of finished counted periods whose length is actually known.
  ///
  /// A single logged bleeding day (for example the start date given during
  /// setup) says when a period began, not how long it lasted, so it only
  /// counts if "No flow" was logged on the very next day. Days left
  /// unlogged could have held bleeding, so they never prove a period ended.
  List<int> countedPeriodLengths(List<CycleDayLog> logs, {DateTime? today}) {
    final dryDays = {
      for (final l in logs)
        if (l.flowLevel == FlowLevel.none) DateUtilsLocal.dayNumber(l.date),
    };
    bool endWasLogged(PeriodEpisode p) {
      final last = DateUtilsLocal.dayNumber(p.lastBleedingDay);
      return dryDays.contains(last + 1);
    }

    return [
      for (final p in countedPeriods(logs, today: today))
        if (!p.mayBeOngoing && (p.lengthDays > 1 || endWasLogged(p)))
          p.lengthDays,
    ];
  }

  List<int> completedPeriodLengths(List<CycleDayLog> logs, {DateTime? today}) =>
      [
        for (final p in periods(logs, today: today))
          if (!p.mayBeOngoing) p.lengthDays,
      ];

  /// Median of [values], or null when empty. The median is used instead of
  /// the mean so one unusual cycle (or one forgotten period) does not skew
  /// the typical value.
  static double? median(List<int> values) {
    if (values.isEmpty) return null;
    final sorted = [...values]..sort();
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid].toDouble()
        : (sorted[mid - 1] + sorted[mid]) / 2;
  }
}
