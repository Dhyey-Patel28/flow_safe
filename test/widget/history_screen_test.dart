import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/models/symptom_log.dart';
import 'package:flow_safe/features/calendar/presentation/history_screen.dart';
import 'package:flow_safe/app/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fixtures.dart';

void main() {
  testWidgets('lists logged days by month and filters by year', (tester) async {
    final logs = <CycleDayLog>[
      logFor(DateTime(2025, 3, 2), flowLevel: FlowLevel.light),
      logFor(DateTime(2026, 5, 9), flowLevel: FlowLevel.heavy),
      logFor(DateTime(2026, 5, 10), flowLevel: FlowLevel.medium),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allCycleLogsProvider.overrideWith((ref) => Stream.value(logs)),
          allSymptomLogsProvider.overrideWith(
            (ref) => Stream.value([
              SymptomLog(
                id: 's',
                date: DateTime(2024, 11, 4),
                symptomId: 'cramps',
                severity: 1,
              ),
            ]),
          ),
        ],
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('May 2026'), findsOneWidget);
    expect(find.text('March 2025'), findsOneWidget);
    // A day with only symptoms still appears.
    expect(find.text('November 2024'), findsOneWidget);
    expect(find.textContaining('Symptoms'), findsOneWidget);

    await tester.tap(find.text('2025'));
    await tester.pumpAndSettle();
    expect(find.text('March 2025'), findsOneWidget);
    expect(find.text('May 2026'), findsNothing);
  });

  testWidgets('search finds notes and symptoms and says when nothing matches', (
    tester,
  ) async {
    final logs = <CycleDayLog>[
      logFor(
        DateTime(2026, 5, 9),
        flowLevel: FlowLevel.heavy,
        note: 'Doctor visit',
      ),
      logFor(DateTime(2026, 5, 10), flowLevel: FlowLevel.light),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allCycleLogsProvider.overrideWith((ref) => Stream.value(logs)),
          allSymptomLogsProvider.overrideWith(
            (ref) => Stream.value([
              SymptomLog(
                id: 's',
                date: DateTime(2026, 4, 2),
                symptomId: 'headache',
                severity: 2,
              ),
            ]),
          ),
        ],
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'doctor');
    await tester.pumpAndSettle();
    expect(find.text('May 2026'), findsOneWidget);
    expect(find.text('April 2026'), findsNothing);

    await tester.enterText(find.byType(TextField), 'headache');
    await tester.pumpAndSettle();
    expect(find.text('April 2026'), findsOneWidget);
    expect(find.text('May 2026'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nothing matches your search.'), findsOneWidget);
  });
}
