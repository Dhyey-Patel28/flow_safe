import 'package:flow_safe/services/predictions/population_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const m = PopulationCycleModel.v1;

  test('personal history quickly outweighs the population model', () {
    expect(m.personalWeight(0), 0);
    expect(m.personalWeight(1), closeTo(0.64, 0.01));
    expect(m.personalWeight(3), closeTo(0.84, 0.01));
    expect(m.personalWeight(12), greaterThan(0.95));
  });

  test('blending moves toward the person, never past them', () {
    expect(m.blendedCycleDays(40, 0), 29);
    expect(m.blendedCycleDays(40, 1), closeTo(36.0, 0.1));
    expect(m.blendedCycleDays(22, 2), inInclusiveRange(22, 29));
  });

  test('the no-history window spans the published 22-36 day range', () {
    expect(m.meanCycleDays - m.populationHalfWidthDays, 22);
    expect(m.meanCycleDays + m.populationHalfWidthDays, 36);
  });
}
