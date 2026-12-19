import 'package:flow_safe/services/predictions/history_review_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fixtures.dart';

void main() {
  test('flags long gaps and marks the very long ones as excluded', () {
    final first = DateTime(2025, 1, 6);
    final logs = periodsWithCycles(first, [28, 90, 143, 29]);
    final gaps = const HistoryReviewService().gaps(logs);
    expect(gaps.map((g) => g.days), [143, 90]);
    expect(gaps.first.excludedFromEstimates, isTrue);
    expect(gaps.last.excludedFromEstimates, isFalse);
  });

  test('regular history has no gaps', () {
    final logs = periodsWithCycles(DateTime(2025, 1, 6), [28, 30, 27]);
    expect(const HistoryReviewService().gaps(logs), isEmpty);
  });
}
