import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/models/symptom_log.dart';
import 'package:flow_safe/services/predictions/personal_patterns_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fixtures.dart';

void main() {
  const service = PersonalPatternsService();
  final first = DateTime(2025, 1, 6);
  final today = DateTime(2025, 12, 1);

  /// Five 28-day cycles, each a 5-day period with the given flow per day.
  List<CycleDayLog> history(
    List<FlowLevel> flow, {
    int cycles = 5,
    int? painOnDay2,
  }) {
    final logs = <CycleDayLog>[];
    for (var c = 0; c < cycles; c++) {
      final start = DateTime(first.year, first.month, first.day + c * 28);
      for (var d = 0; d < flow.length; d++) {
        logs.add(
          logFor(
            DateTime(start.year, start.month, start.day + d),
            flowLevel: flow[d],
            painLevel: d == 1 ? painOnDay2 : null,
          ),
        );
      }
    }
    return logs;
  }

  const shape = [
    FlowLevel.light,
    FlowLevel.heavy,
    FlowLevel.medium,
    FlowLevel.light,
    FlowLevel.light,
  ];

  test('needs at least three finished periods', () {
    expect(
      service.analyze(history(shape, cycles: 2), [], today: today),
      isEmpty,
    );
    expect(
      service.analyze(history(shape, cycles: 3), [], today: today),
      isNotEmpty,
    );
  });

  test('finds the day that is usually heavy, with the evidence', () {
    final found = service.analyze(history(shape), [], today: today);
    final heavy = found.singleWhere((p) => p.kind == PatternKind.heavyDay);
    expect(heavy.dayOfPeriod, 2);
    expect(heavy.hits, heavy.observed);
    expect(heavy.evidence, contains('day 2'));
  });

  test('days left unlogged are not counted as "not heavy"', () {
    // Day 2 only logged in 3 of 5 periods, heavy each time it was logged.
    final logs = history(shape)
      ..removeWhere(
        (l) =>
            l.date == DateTime(first.year, first.month, first.day + 1) ||
            l.date == DateTime(first.year, first.month, first.day + 29),
      );
    final heavy = service
        .analyze(logs, [], today: today)
        .singleWhere((p) => p.kind == PatternKind.heavyDay);
    expect(heavy.observed, 3);
    expect(heavy.hits, 3);
  });

  test('a one-off heavy day is not a pattern', () {
    const calm = [
      FlowLevel.light,
      FlowLevel.medium,
      FlowLevel.medium,
      FlowLevel.light,
      FlowLevel.light,
    ];
    final logs = history(calm)
      ..removeWhere((l) => l.date == DateTime(2025, 1, 7))
      ..add(logFor(DateTime(2025, 1, 7), flowLevel: FlowLevel.heavy));
    final found = service.analyze(logs, [], today: today);
    expect(found.where((p) => p.kind == PatternKind.heavyDay), isEmpty);
  });

  test('pain pattern and symptoms before a period', () {
    final symptoms = <SymptomLog>[
      for (var c = 1; c < 5; c++)
        SymptomLog(
          id: 's$c',
          date: DateTime(first.year, first.month, first.day + c * 28 - 2),
          symptomId: 'cramps',
          severity: 2,
        ),
    ];
    final found = service.analyze(
      history(shape, painOnDay2: 7),
      symptoms,
      today: today,
    );
    expect(found.any((p) => p.kind == PatternKind.painDay), isTrue);
    final sym = found.singleWhere(
      (p) => p.kind == PatternKind.symptomBeforePeriod,
    );
    expect(sym.symptomId, 'cramps');
    expect(sym.headline, contains('cramps'));
  });

  test('note-only lead-ups do not count against a symptom', () {
    final base = history(shape);
    // Cramps before 3 periods; the other two lead-ups hold only a note.
    final symptoms = <SymptomLog>[
      for (var c = 1; c <= 3; c++)
        SymptomLog(
          id: 'c$c',
          date: DateTime(first.year, first.month, first.day + c * 28 - 1),
          symptomId: 'cramps',
          severity: 1,
        ),
    ];
    final withNotes = [
      ...base,
      for (var c = 4; c <= 4; c++)
        logFor(
          DateTime(first.year, first.month, first.day + c * 28 - 1),
          noFlowRecorded: true,
          note: 'busy week',
        ),
    ];
    final found = service.analyze(withNotes, symptoms, today: today);
    final sym = found.singleWhere(
      (p) => p.kind == PatternKind.symptomBeforePeriod,
    );
    expect(sym.hits, 3);
    expect(sym.observed, 3);
  });

  test('pain logged after a short period ended is not counted', () {
    // One-day periods: pain on "day 2" is outside the period.
    final logs = <CycleDayLog>[
      for (var c = 0; c < 5; c++) ...[
        logFor(DateTime(first.year, first.month, first.day + c * 28)),
        logFor(
          DateTime(first.year, first.month, first.day + c * 28 + 1),
          noFlowRecorded: true,
          painLevel: 8,
        ),
      ],
    ];
    final found = service.analyze(logs, [], today: today);
    expect(found.where((p) => p.kind == PatternKind.painDay), isEmpty);
  });

  test('recommendation: tomorrow heavy during a period', () {
    final patterns = service.analyze(history(shape), [], today: today);
    final tip = const RecommendationService().forToday(
      patterns: patterns,
      cycleDay: 1,
      periodInProgress: true,
    );
    expect(tip, isNotNull);
    expect(tip!.text, contains('Tomorrow'));
    expect(tip.because, contains('day 2'));
    expect(
      const RecommendationService().forToday(
        patterns: patterns,
        cycleDay: 4,
        periodInProgress: true,
      ),
      isNull,
    );
  });

  test('no patterns, no recommendation', () {
    expect(
      const RecommendationService().forToday(
        patterns: const [],
        cycleDay: 1,
        periodInProgress: true,
      ),
      isNull,
    );
  });
}
