import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/features/settings/presentation/reminder_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../_fake_reminders.dart';

void main() {
  testWidgets('reminder is off by default and can be switched on and off', (
    tester,
  ) async {
    final fake = FakeReminderService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [reminderServiceProvider.overrideWithValue(fake)],
        child: const MaterialApp(home: ReminderScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(fake.time, isNull);
    expect(find.text('Time'), findsNothing);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(fake.time, isNotNull);
    expect(find.text('Time'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(fake.time, isNull);
    expect(fake.disabledCount, 1);
  });
}
