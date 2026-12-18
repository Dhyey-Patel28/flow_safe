import 'package:drift/drift.dart' show LazyDatabase, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flow_safe/app/app.dart';
import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/services/security/app_lock_service.dart';
import 'package:flow_safe/data/local_db/app_database.dart';
import 'package:flow_safe/data/local_db/database_encryption.dart';
import 'package:flow_safe/services/security/secure_key_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// If the database cannot be unlocked, the app must explain that clearly
/// instead of staying on the splash screen (Riverpod 3 retries failed
/// providers by default, which kept the app "loading" forever).
void main() {
  // "Try again" deliberately opens a second (test) database.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'a locked database shows the explanation screen, not the splash',
    (tester) async {
      final db = AppDatabase.forTesting(
        LazyDatabase(() async => throw const DatabaseKeyRejectedException()),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appLockStoreProvider.overrideWithValue(InMemoryAppLockStore()),
            databaseProvider.overrideWithValue(db),
            deviceKeyStoreProvider.overrideWithValue(InMemoryDeviceKeyStore()),
          ],
          child: const PrivateCycleApp(),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('FlowSafe can\'t unlock your data'), findsOneWidget);
      expect(find.text('Code: FS-KEY-REJECTED'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Start fresh'), findsOneWidget);

      // Let Drift finish closing its query streams before the test ends.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    },
  );

  testWidgets('"Try again" recovers once the problem has cleared', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appLockStoreProvider.overrideWithValue(InMemoryAppLockStore()),
          deviceKeyStoreProvider.overrideWithValue(InMemoryDeviceKeyStore()),
          databaseProvider.overrideWith((ref) {
            attempts++;
            final db = attempts == 1
                ? AppDatabase.forTesting(
                    LazyDatabase(
                      () async => throw const DatabaseKeyStoreException('busy'),
                    ),
                  )
                : AppDatabase.forTesting(NativeDatabase.memory());
            ref.onDispose(() => db.close().catchError((_) {}));
            return db;
          }),
        ],
        child: const PrivateCycleApp(),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    expect(find.text("Secure storage isn't responding"), findsOneWidget);
    expect(
      find.text('Start fresh'),
      findsNothing,
    ); // only offered for a lost key

    await tester.tap(find.text('Try again'));
    await settle();
    expect(attempts, 2);
    expect(find.text('Welcome to FlowSafe'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
