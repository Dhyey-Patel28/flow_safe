import '../../data/models/cycle_prediction.dart';

class PredictionService {
  CyclePrediction predictNextPeriodWindow() {
    final now = DateTime.now();

    return CyclePrediction(
      predictedStartMin: now.add(const Duration(days: 25)),
      predictedStartMax: now.add(const Duration(days: 31)),
      confidence: PredictionConfidence.low,
      explanation:
          'This is a placeholder prediction. Real predictions will use local history only.',
      generatedAt: now,
    );
  }
}