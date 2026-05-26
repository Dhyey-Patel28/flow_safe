import 'flow_level.dart';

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
  final FlowLevel flowLevel;
  final int? painLevel; // 1 to 10, nullable
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
}
