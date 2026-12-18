import 'dart:async';

import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/app/theme.dart';
import 'package:flow_safe/data/models/cycle_day_log.dart';
import 'package:flow_safe/data/repositories_memory/in_memory_cycle_log_repository.dart';
import 'package:flow_safe/widgets/flow_safe_day_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Saving writes the whole day, so the editor must not save before the
/// stored day (with its note and pain level) has loaded.
void main() {
  testWidgets('the day editor can\'t save until the day has loaded', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final repo = InMemoryCycleLogRepository();
    final neverLoads = StreamController<CycleDayLog?>();
    addTearDown(neverLoads.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          cycleLogRepositoryProvider.overrideWithValue(repo),
          cycleLogForDateProvider.overrideWith(
            (ref, date) => neverLoads.stream,
          ),
        ],
        child: MaterialApp(
          theme: PrivateCycleTheme.light(),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  FlowSafeDaySheet.show(context, date: DateTime(2026, 3, 1)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Loading this day…'), findsOneWidget);
    final save = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save'),
    );
    expect(save.onPressed, isNull);
    await tester.tap(find.text('Heavy'), warnIfMissed: false);
    await tester.pump();
    expect(await repo.all(), isEmpty);
  });
}
