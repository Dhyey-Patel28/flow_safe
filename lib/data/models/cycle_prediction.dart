class CyclePrediction {
  const CyclePrediction({
    required this.predictedStartMin,
    required this.predictedStartMax,
    required this.confidence,
    required this.explanation,
    required this.generatedAt,
  });

  final DateTime predictedStartMin;
  final DateTime predictedStartMax;
  final PredictionConfidence confidence;
  final String explanation;
  final DateTime generatedAt;
}

enum PredictionConfidence {
  low,
  medium,
  high;

  String get label {
    switch (this) {
      case PredictionConfidence.low:
        return 'Low';
      case PredictionConfidence.medium:
        return 'Medium';
      case PredictionConfidence.high:
        return 'High';
    }
  }
}
