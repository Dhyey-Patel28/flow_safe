import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/app/theme.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/features/my_data/presentation/delete_data_screen.dart';
import 'package:flow_safe/services/security/data_deletion_service.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flutter/material.dart';

import '../_fake_reminders.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Deletion that is waiting on the phone must not be interrupted by Back,
/// because the screen's remaining steps still need to run.
class _SlowDeletion extends DataDeletionService {
  _SlowDeletion(Directory dir)
    : super(
        keyStore: InMemoryDeviceKeyStore.withKey(),
        dataDirectory: () async => dir,
      );

  final release = Completer<void>();

  @override
  Future<void> deleteEverything() => release.future;
}

void main() {
  testWidgets('Back is blocked while deletion runs, then allowed', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final dir = Directory.systemTemp.createTempSync('flowsafe_delete_back');
    final deletion = _SlowDeletion(dir);
    addTearDown(() {
      db.close();
      dir.deleteSync(recursive: true);
    });

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.push('/delete'),
              child: const Text('open'),
            ),
          ),
        ),
        GoRoute(path: '/delete', builder: (_, _) => const DeleteDataScreen()),
        GoRoute(
          path: '/onboarding',
          builder: (_, _) => const Scaffold(body: Text('welcome')),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          dataDeletionServiceProvider.overrideWithValue(deletion),
          reminderServiceProvider.overrideWithValue(FakeReminderService()),
        ],
        child: MaterialApp.router(
          theme: PrivateCycleTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete all data'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    // The system Back gesture does nothing while deletion is waiting.
    await tester.binding.handlePopRoute();
    // Let a page removal finish; the spinner never settles, so pump by
    // time instead of pumpAndSettle.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DeleteDataScreen), findsOneWidget);

    deletion.release.complete();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.text('welcome'), findsOneWidget);
  });
}
