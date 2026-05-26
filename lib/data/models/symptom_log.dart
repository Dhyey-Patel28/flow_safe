class SymptomLog {
  const SymptomLog({
    required this.id,
    required this.date,
    required this.symptomId,
    required this.severity,
    this.note,
  });

  final String id;
  final DateTime date;
  final String symptomId;
  final int severity;
  final String? note;
}
