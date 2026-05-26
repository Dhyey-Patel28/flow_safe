import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';

/// Builds a [CycleDayLog] for a date with sensible defaults. Pass a
/// `flowLevel` to mark a flowing day; defaults to [FlowLevel.medium].
CycleDayLog logFor(
  DateTime date, {
  FlowLevel flowLevel = FlowLevel.medium,
  int? painLevel,
  String? note,
  String? id,
}) {
  final d = DateTime(date.year, date.month, date.day);
  return CycleDayLog(
    id: id ?? 'log-${d.toIso8601String()}',
    date: d,
    flowLevel: flowLevel,
    painLevel: painLevel,
    note: note,
    createdAt: d,
    updatedAt: d,
  );
}

/// Builds N consecutive flowing days starting at `start`.
List<CycleDayLog> consecutiveFlow(
  DateTime start,
  int length, {
  FlowLevel flowLevel = FlowLevel.medium,
}) {
  return [
    for (var i = 0; i < length; i++)
      logFor(start.add(Duration(days: i)), flowLevel: flowLevel),
  ];
}
