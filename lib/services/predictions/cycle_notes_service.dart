import '../../data/local_db/date_utils_local.dart';
import '../../data/models/cycle_day_log.dart';
import 'cycle_stats_service.dart';
import 'population_model.dart';
import 'prediction_service.dart';

enum CycleNoteKind {
  /// Every recent cycle was within FIGO's limits for ages 18 to 45.
  withinRanges,

  /// Just the numbers: neither clearly within nor clearly outside.
  summary,
  longCycles,
  shortCycles,
  variable,

  /// Bleeding logged soon after a period started: FlowSafe can't tell
  /// whether it was a new period.
  closeTogether,
}

/// A factual, on-device observation about recent cycles, compared with
/// FIGO 2018 ranges ([TypicalRanges]). Notes never diagnose; they only
/// suggest mentioning something to a clinician if it keeps happening.
class CycleNote {
  const CycleNote(this.kind, this.title, this.body);

  final CycleNoteKind kind;
  final String title;
  final String body;

  /// Notes that suggest mentioning something to a doctor or nurse.
  bool get worthMentioning =>
      kind == CycleNoteKind.longCycles ||
      kind == CycleNoteKind.shortCycles ||
      kind == CycleNoteKind.variable ||
      kind == CycleNoteKind.closeTogether;
}

/// Turns the logs on this device into [CycleNote]s. Runs in memory only and
/// keeps nothing.
///
/// Every cycle is checked on its own, not just the middle value, so one
/// cycle outside a range is never hidden behind a "typical" summary.
/// Reassurance is only given under FIGO's strictest limits, because
/// FlowSafe doesn't know the person's age.
class CycleNotesService {
  const CycleNotesService({CycleStatsService stats = const CycleStatsService()})
    : _stats = stats;

  final CycleStatsService _stats;

  /// Notes need at least this many recent cycles to show a pattern.
  static const minCycles = 3;

  /// At most this many recent cycles are considered...
  static const recentCycles = 6;

  /// ...and only cycles that ended within this many days.
  static const lookbackDays = 365;

  /// FIGO's strictest regularity limit (ages 26–41), which every age from
  /// 18 to 45 meets.
  static const strictVariationDays = 7;

  List<CycleNote> notesFor(List<CycleDayLog> logs, {required DateTime today}) {
    bool recent(DateTime d) {
      final age = DateUtilsLocal.daysBetween(d, today);
      return age >= 0 && age <= lookbackDays;
    }

    // The same counted starts as the cycle day and estimates use.
    final starts = _stats.countedStartDates(logs);
    final cycles = <int>[
      for (var i = 1; i < starts.length; i++)
        if (recent(starts[i]))
          DateUtilsLocal.daysBetween(starts[i - 1], starts[i]),
    ];
    final closeTogether = [
      for (final u in _stats.uncountedStarts(logs))
        if (recent(u.start)) u.daysAfter,
    ];
    // Starts this close are left out of cycle lengths, so they are never
    // silently ignored either: they rule out any reassuring note.
    final closeNote = closeTogether.isEmpty
        ? null
        : CycleNote(
            CycleNoteKind.closeTogether,
            'Bleeding was logged soon after a period',
            'In the past year, bleeding was logged '
                '${closeTogether.length == 1 ? 'once' : '${closeTogether.length} times'} '
                'less than ${PredictionService.minPlausibleCycleDays} days '
                'after a period started (shortest gap: '
                '${closeTogether.reduce((a, b) => a < b ? a : b)} days). '
                'FlowSafe can\'t tell whether that was a new period or a gap '
                'in logging, so it isn\'t counted as a cycle. If bleeding '
                'between periods keeps happening, it may be worth mentioning '
                'to a doctor or nurse.',
          );
    if (cycles.length < minCycles) {
      return closeNote == null ? const [] : [closeNote];
    }
    final latest = cycles.length > recentCycles
        ? cycles.sublist(cycles.length - recentCycles)
        : cycles;
    final n = latest.length;
    final shortest = latest.reduce((a, b) => a < b ? a : b);
    final longest = latest.reduce((a, b) => a > b ? a : b);
    final spread = longest - shortest;
    final long = latest.where((c) => c > TypicalRanges.longestCycleDays).length;
    final short = latest
        .where((c) => c < TypicalRanges.shortestCycleDays)
        .length;

    String count(int k) => k == n ? 'All $n' : '$k of your last $n';
    const range =
        '${TypicalRanges.shortestCycleDays}–${TypicalRanges.longestCycleDays}';

    final notes = <CycleNote>[?closeNote];
    if (long > 0) {
      notes.add(
        CycleNote(
          CycleNoteKind.longCycles,
          'Some cycles were longer than ${TypicalRanges.longestCycleDays} days',
          '${count(long)} cycles were longer than '
              '${TypicalRanges.longestCycleDays} days (longest: $longest). '
              'FIGO guidelines describe cycles of $range days as typical '
              'for ages 18 to 45. If long cycles keep happening, it may be '
              'worth '
              'mentioning to a doctor or nurse.',
        ),
      );
    }
    if (short > 0) {
      notes.add(
        CycleNote(
          CycleNoteKind.shortCycles,
          'Some cycles were shorter than ${TypicalRanges.shortestCycleDays} '
              'days',
          '${count(short)} cycles were shorter than '
              '${TypicalRanges.shortestCycleDays} days (shortest: $shortest). '
              'FIGO guidelines describe cycles of $range days as typical '
              'for ages 18 to 45. If short cycles keep happening, it may be '
              'worth '
              'mentioning to a doctor or nurse.',
        ),
      );
    }
    if (spread > TypicalRanges.cycleVariationDays) {
      notes.add(
        CycleNote(
          CycleNoteKind.variable,
          'Your cycle length has varied',
          'Your last $n cycles ranged from $shortest to $longest days, a '
              'difference of $spread days. FIGO guidelines describe up to 7–9 '
              'days (depending on age, for ages 18 to 45) as regular. A missed log can also '
              'make cycles look longer than they were.',
        ),
      );
    }
    if (notes.isNotEmpty) return notes;

    if (spread <= strictVariationDays) {
      return [
        CycleNote(
          CycleNoteKind.withinRanges,
          'Your last $n cycles',
          'They ranged from $shortest to $longest days. Each was within the '
              '$range day range, and they varied by $spread days or less, '
              'within the regularity limits FIGO gives for ages 18 to 45.',
        ),
      ];
    }
    return [
      CycleNote(
        CycleNoteKind.summary,
        'Your last $n cycles',
        'They ranged from $shortest to $longest days. Each was within the '
            '$range day range.',
      ),
    ];
  }
}
