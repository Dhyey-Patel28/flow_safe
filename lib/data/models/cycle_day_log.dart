import 'flow_level.dart';

/// What was recorded for one calendar day.
///
/// A day with no [CycleDayLog] at all was not logged. A log whose
/// [flowLevel] is [FlowLevel.none] means the person recorded "no flow". A
/// null [flowLevel] means only pain or a note was recorded and flow is
/// unknown.
class CycleDayLog {
  const CycleDayLog({
    required this.id,
    required this.date,
    required this.flowLevel,
    this.painLevel,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final DateTime date;
  final FlowLevel? flowLevel;
  final int? painLevel; // 1 to 10; null when not recorded
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
}
