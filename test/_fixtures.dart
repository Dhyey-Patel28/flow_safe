import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';

/// Builds a [CycleDayLog] for a date with sensible defaults. Pass a
/// `flowLevel` to mark a flowing day; defaults to [FlowLevel.medium].
/// Pass `flowLevel: null` with [noFlowRecorded] for a pain/note-only day.
CycleDayLog logFor(
  DateTime date, {
  FlowLevel flowLevel = FlowLevel.medium,
  bool noFlowRecorded = false,
  int? painLevel,
  String? note,
  String? id,
}) {
  final d = DateTime(date.year, date.month, date.day);
  return CycleDayLog(
    id: id ?? 'log-${d.toIso8601String()}',
    date: d,
    flowLevel: noFlowRecorded ? null : flowLevel,
    painLevel: painLevel,
    note: note,
    createdAt: d,
    updatedAt: d,
  );
}

/// Builds N consecutive days with the same flow starting at `start`.
List<CycleDayLog> consecutiveFlow(
  DateTime start,
  int length, {
  FlowLevel flowLevel = FlowLevel.medium,
}) {
  return [
    for (var i = 0; i < length; i++)
      logFor(
        DateTime(start.year, start.month, start.day + i),
        flowLevel: flowLevel,
      ),
  ];
}

/// Periods of [periodDays] bleeding days starting at [firstStart], with
/// consecutive starts separated by each value in [cycleLengths].
List<CycleDayLog> periodsWithCycles(
  DateTime firstStart,
  List<int> cycleLengths, {
  int periodDays = 4,
}) {
  final logs = <CycleDayLog>[];
  var start = firstStart;
  logs.addAll(consecutiveFlow(start, periodDays));
  for (final length in cycleLengths) {
    start = DateTime(start.year, start.month, start.day + length);
    logs.addAll(consecutiveFlow(start, periodDays));
  }
  return logs;
}
