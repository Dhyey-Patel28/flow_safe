import 'package:drift/native.dart';
import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/app/theme.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/repositories/cycle_log_repository.dart';
import 'package:flow_safe/features/calendar/presentation/calendar_screen.dart';
import 'package:flow_safe/features/calendar/presentation/history_screen.dart';
import 'package:flow_safe/features/insights/presentation/insights_screen.dart';
import 'package:flow_safe/features/calendar/presentation/log_range_screen.dart';
import 'package:flow_safe/features/my_data/presentation/appointment_summary_screen.dart';
import 'package:flow_safe/features/my_data/presentation/my_data_screen.dart';
import 'package:flow_safe/features/my_data/presentation/privacy_policy_screen.dart';
import 'package:flow_safe/features/settings/presentation/settings_screen.dart';
import 'package:flow_safe/features/today/presentation/today_screen.dart';
import 'package:flow_safe/services/security/app_lock_service.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flow_safe/widgets/lumi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fixtures.dart';

/// Main screens on a small phone at 200% text: nothing may overflow.
void main() {
  final screens = <String, Widget>{
    'Today': const TodayScreen(),
    'Calendar': const CalendarScreen(),
    'All logs': const HistoryScreen(),
    'Insights': const InsightsScreen(),
    'My Data': const MyDataScreen(),
    'Settings': const SettingsScreen(),
    'Privacy policy': const PrivacyPolicyScreen(),
    'Appointment summary': const AppointmentSummaryScreen(),
    'Log several days': const LogRangeScreen(),
  };

  for (final e in screens.entries) {
    testWidgets('${e.key} fits at 200% text on a 360x640 phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      // A few cycles, so charts, estimates and lists have real content.
      final today = DateTime.now();
      final first = DateTime(today.year, today.month, today.day - 120);
      await tester.runAsync(() async {
        final repo = DriftCycleLogRepository(db);
        for (final log in periodsWithCycles(first, [28, 30, 27])) {
          await repo.upsert(log);
        }
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appLockStoreProvider.overrideWithValue(InMemoryAppLockStore()),
            databaseProvider.overrideWithValue(db),
            deviceKeyStoreProvider.overrideWithValue(
              InMemoryDeviceKeyStore.withKey(),
            ),
          ],
          child: MaterialApp(
            theme: PrivateCycleTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: e.value,
          ),
        ),
      );
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
      final problem = tester.takeException();
      if (e.value is TodayScreen) {
        expect(find.byType(Lumi).hitTestable(), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('Lumi')), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(db.close);
      expect(problem, isNull);
    });
  }
}
