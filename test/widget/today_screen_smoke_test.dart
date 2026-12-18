import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/app/theme.dart';
import 'package:flow_safe/data/local_db/date_utils_local.dart';
import 'package:flow_safe/data/models/flow_level.dart';
import 'package:flow_safe/data/repositories_memory/in_memory_cycle_log_repository.dart';
import 'package:flow_safe/data/repositories_memory/in_memory_settings_repository.dart';
import 'package:flow_safe/data/repositories_memory/in_memory_symptom_repository.dart';
import 'package:flow_safe/features/today/presentation/today_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('TodayScreen logs a flow level when a tile is tapped', (
    tester,
  ) async {
    final cycleRepo = InMemoryCycleLogRepository();
    final settingsRepo = InMemorySettingsRepository();
    final symptomRepo = InMemorySymptomRepository();

    addTearDown(() async {
      await cycleRepo.dispose();
      await settingsRepo.dispose();
      await symptomRepo.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          cycleLogRepositoryProvider.overrideWithValue(cycleRepo),
          settingsRepositoryProvider.overrideWithValue(settingsRepo),
          symptomRepositoryProvider.overrideWithValue(symptomRepo),
        ],
        child: MaterialApp(
          theme: PrivateCycleTheme.light(),
          home: const TodayScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('How is your flow today?'), findsOneWidget);

    // With no history there is no invented date, only an honest empty state.
    await tester.scrollUntilVisible(
      find.text('No estimate yet'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No estimate yet'), findsOneWidget);
    expect(find.textContaining('Next period'), findsNothing);

    final lightTile = find.text('Light').first;
    await tester.ensureVisible(lightTile);
    await tester.pumpAndSettle();
    await tester.tap(lightTile, warnIfMissed: false);
    await tester.pumpAndSettle();

    final today = DateUtilsLocal.dateOnly(DateTime.now());
    final stored = await cycleRepo.all();
    expect(stored, hasLength(1));
    expect(stored.single.date, today);
    expect(stored.single.flowLevel, FlowLevel.light);

    expect(find.textContaining('logged for today'), findsOneWidget);
  });
}
