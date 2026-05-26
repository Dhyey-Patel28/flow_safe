class ImportPreview {
  const ImportPreview({
    required this.cycleLogCount,
    required this.symptomLogCount,
    required this.noteCount,
    required this.createdAt,
  });

  final int cycleLogCount;
  final int symptomLogCount;
  final int noteCount;
  final DateTime createdAt;
}
