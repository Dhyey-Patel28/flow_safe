import 'package:intl/intl.dart';

import '../../data/local_db/date_utils_local.dart';
import '../../data/models/cycle_day_log.dart';
import '../../data/models/flow_level.dart';
import '../../data/models/symptom_log.dart';
import '../../data/models/symptoms.dart';
import '../predictions/cycle_stats_service.dart';

/// A short, plain-text summary of what a person logged in a date range, for
/// sharing with a clinician. Built on the device from their own logs. It
/// states only what was logged: days left unlogged are unknown, and nothing
/// here is a diagnosis. Notes are left out unless asked for.
class AppointmentSummaryService {
  const AppointmentSummaryService({CycleStatsService? stats})
    : _stats = stats ?? const CycleStatsService();

  final CycleStatsService _stats;

  String build({
    required List<CycleDayLog> logs,
    required List<SymptomLog> symptoms,
    required DateTime start,
    required DateTime end,
    bool includeNotes = false,
  }) {
    final from = DateUtilsLocal.dateOnly(start);
    final to = DateUtilsLocal.dateOnly(end);
    bool inRange(DateTime d) {
      final day = DateUtilsLocal.dateOnly(d);
      return !day.isBefore(from) && !day.isAfter(to);
    }

    final fmt = DateFormat('d MMM y');
    final out = StringBuffer()
      ..writeln('FlowSafe summary')
      ..writeln('${fmt.format(from)} to ${fmt.format(to)}')
      ..writeln();

    final dayLogs = [
      for (final l in logs)
        if (inRange(l.date)) l,
    ]..sort((a, b) => a.date.compareTo(b.date));

    // Cycles: consecutive counted starts that both fall in the range.
    final starts = [
      for (final s in _stats.countedStartDates(logs))
        if (inRange(s)) s,
    ];
    final lengths = [
      for (var i = 1; i < starts.length; i++)
        DateUtilsLocal.daysBetween(starts[i - 1], starts[i]),
    ];
    out.writeln('Periods and cycles');
    out.writeln('- Period starts in this range: ${starts.length}');
    if (lengths.isEmpty) {
      out.writeln('- Not enough logged cycles to give cycle lengths');
    } else {
      final sorted = [...lengths]..sort();
      out
        ..writeln(
          '- Days between logged starts: ${lengths.join(', ')}'
          '${sorted.last > 60 ? ' (a long gap may mean a period was not logged)' : ''}',
        )
        ..writeln(
          '- Typical ${CycleStatsService.median(lengths)!.toStringAsFixed(0)}, '
          'shortest ${sorted.first}, longest ${sorted.last}',
        );
    }
    final periodLengths = [
      for (final p in _stats.countedPeriods(logs))
        if (inRange(p.start) && !p.mayBeOngoing && p.lengthDays > 1)
          p.lengthDays,
    ];
    if (periodLengths.isNotEmpty) {
      out.writeln(
        '- Bleeding lasted (days): ${periodLengths.join(', ')} '
        '(periods with more than one logged bleeding day; first to last logged day)',
      );
    }
    out.writeln();

    final heavy = [
      for (final l in dayLogs)
        if (l.flowLevel != null && l.flowLevel!.index >= FlowLevel.heavy.index)
          l,
    ];
    final withFlow = dayLogs.where((l) => l.flowLevel != null).length;
    out.writeln('Flow');
    out.writeln('- Days with flow recorded: $withFlow');
    out.writeln(
      '- Days logged heavy or very heavy: ${heavy.length}'
      '${heavy.isEmpty ? '' : ' (${heavy.map((l) => DateFormat('d MMM').format(l.date)).join(', ')})'}',
    );
    out.writeln();

    final pains = [
      for (final l in dayLogs)
        if (l.painLevel != null) l,
    ];
    out.writeln('Pain (0 to 10)');
    if (pains.isEmpty) {
      out.writeln('- No pain logged');
    } else {
      final max = pains
          .map((l) => l.painLevel!)
          .reduce((a, b) => a > b ? a : b);
      final high = pains.where((l) => l.painLevel! >= 6).length;
      out
        ..writeln('- Days with pain logged: ${pains.length}')
        ..writeln('- Highest: $max')
        ..writeln('- Days logged at 6 or more: $high');
    }
    out.writeln();

    final bySymptom = <String, List<SymptomLog>>{};
    for (final s in symptoms) {
      if (inRange(s.date)) {
        bySymptom.putIfAbsent(s.symptomId, () => []).add(s);
      }
    }
    out.writeln('Symptoms');
    if (bySymptom.isEmpty) {
      out.writeln('- No symptoms logged');
    } else {
      final entries = bySymptom.entries.toList()
        ..sort((a, b) => b.value.length.compareTo(a.value.length));
      for (final e in entries) {
        final top = e.value
            .map((s) => s.severity)
            .reduce((a, b) => a > b ? a : b);
        out.writeln(
          '- ${SymptomKind.byId(e.key)?.label ?? e.key}: '
          '${e.value.length} day${e.value.length == 1 ? '' : 's'}, '
          'strongest ${SymptomKind.severityLabel(top).toLowerCase()}',
        );
      }
    }

    if (includeNotes) {
      final notes = [
        for (final l in dayLogs)
          if ((l.note ?? '').trim().isNotEmpty) l,
      ];
      out
        ..writeln()
        ..writeln('Notes');
      if (notes.isEmpty) out.writeln('- No notes');
      for (final l in notes) {
        out.writeln(
          '- ${DateFormat('d MMM').format(l.date)}: ${l.note!.trim()}',
        );
      }
    }

    out
      ..writeln()
      ..writeln(
        'Made on the device from days the person logged in FlowSafe. Days '
        'not logged are unknown, not "none". This is a record of what was '
        'logged, not a diagnosis.',
      );
    return out.toString();
  }
}
