import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/features/app_lock/application/app_lock_controller.dart';
import 'package:flow_safe/features/app_lock/presentation/app_lock_gate.dart';
import 'package:flow_safe/services/security/app_lock_service.dart';
import 'package:flow_safe/services/security/biometric_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late InMemoryAppLockStore store;
  late DateTime clock;
  late AppLockService service;
  late FakeBiometricAuth bio;
  late int underTaps;

  setUp(() {
    store = InMemoryAppLockStore();
    clock = DateTime(2026, 12, 18, 9);
    service = AppLockService(
      store: store,
      memoryKiB: 1024,
      passes: 1,
      now: () => clock,
    );
    bio = FakeBiometricAuth();
    underTaps = 0;
  });

  Future<void> pumpGate(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appLockStoreProvider.overrideWithValue(store),
          appLockServiceProvider.overrideWithValue(service),
          biometricAuthProvider.overrideWithValue(bio),
        ],
        child: MaterialApp(
          builder: (context, child) => AppLockGate(
            grace: const Duration(seconds: 30),
            now: () => clock,
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => underTaps++,
                child: const Text('Under the lock'),
              ),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> enter(WidgetTester tester, String pin) async {
    for (final d in pin.split('')) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await settle(tester);
  }

  /// The platform goes inactive first, and frames stop once it is paused.
  Future<void> leave(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  }

  /// Whether a tap on the app underneath still reaches it.
  Future<bool> reachable(WidgetTester tester) async {
    final before = underTaps;
    await tester.tap(find.text('Under the lock'), warnIfMissed: false);
    await tester.pump();
    return underTaps > before;
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(AppLockGate)));

  testWidgets('with no lock the app opens straight away', (tester) async {
    await pumpGate(tester);
    expect(find.text('FlowSafe is locked'), findsNothing);
    await tester.tap(find.text('Under the lock'));
    expect(underTaps, 1);
  });

  testWidgets('a lock hides the app until the right PIN is entered', (
    tester,
  ) async {
    await tester.runAsync(() => service.setPin('483920'));
    await pumpGate(tester);

    expect(find.text('FlowSafe is locked'), findsOneWidget);
    // The app is still there but cannot be touched or read.
    expect(await reachable(tester), isFalse);

    await enter(tester, '111222');
    expect(find.textContaining('isn\'t the PIN'), findsOneWidget);
    expect(find.text('FlowSafe is locked'), findsOneWidget);

    await enter(tester, '483920');
    expect(find.text('FlowSafe is locked'), findsNothing);
    expect(find.text('Under the lock'), findsOneWidget);
  });

  testWidgets('five wrong PINs show a wait and disable the pad', (
    tester,
  ) async {
    await tester.runAsync(() => service.setPin('483920'));
    await pumpGate(tester);
    for (var i = 0; i < 5; i++) {
      await enter(tester, '111222');
    }
    expect(find.textContaining('Too many tries'), findsOneWidget);

    // Even the right PIN is ignored while waiting.
    await enter(tester, '483920');
    expect(find.text('FlowSafe is locked'), findsOneWidget);

    // Remove the pending timer so the test ends cleanly.
    container(tester).invalidate(appLockControllerProvider);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('leaving for longer than the grace locks again', (tester) async {
    await tester.runAsync(() => service.setPin('483920'));
    await pumpGate(tester);
    await enter(tester, '483920');
    expect(find.text('Under the lock'), findsOneWidget);

    await leave(tester);
    // Out of sight, the app is covered.
    expect(await reachable(tester), isFalse);
    clock = clock.add(const Duration(seconds: 31));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(find.text('FlowSafe is locked'), findsOneWidget);
  });

  testWidgets('a short trip away does not lock', (tester) async {
    await tester.runAsync(() => service.setPin('483920'));
    await pumpGate(tester);
    await enter(tester, '483920');

    await leave(tester);
    clock = clock.add(const Duration(seconds: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(find.text('FlowSafe is locked'), findsNothing);
    expect(find.text('Under the lock'), findsOneWidget);
  });

  testWidgets('a clock moved backwards counts as away too long', (
    tester,
  ) async {
    await tester.runAsync(() => service.setPin('483920'));
    await pumpGate(tester);
    await enter(tester, '483920');
    await leave(tester);
    clock = clock.subtract(const Duration(hours: 2));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(find.text('FlowSafe is locked'), findsOneWidget);
  });

  testWidgets('unreadable lock storage keeps the app closed', (tester) async {
    await tester.runAsync(() => service.setPin('483920'));
    store.failing = true;
    await pumpGate(tester);
    expect(find.textContaining('couldn\'t check its lock'), findsOneWidget);
    expect(await reachable(tester), isFalse);

    store.failing = false;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('FlowSafe is locked'), findsOneWidget);
  });

  testWidgets('fingerprint unlock opens the app when switched on', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await service.setPin('483920');
      await service.setBiometric(true);
    });
    await pumpGate(tester);
    expect(bio.prompts, 1);
    expect(find.text('Under the lock'), findsOneWidget);
  });

  testWidgets('a refused fingerprint leaves the PIN pad', (tester) async {
    bio.succeeds = false;
    await tester.runAsync(() async {
      await service.setPin('483920');
      await service.setBiometric(true);
    });
    await pumpGate(tester);
    expect(bio.prompts, 1);
    expect(find.text('FlowSafe is locked'), findsOneWidget);
    expect(find.bySemanticsLabel('Unlock with fingerprint or face'), findsOne);
  });

  testWidgets('Forgot PIN explains and can be backed out of', (tester) async {
    await tester.runAsync(() => service.setPin('483920'));
    await pumpGate(tester);
    await tester.tap(find.text('Forgot PIN?'));
    await tester.pump();
    expect(find.text('Forgot your PIN?'), findsOneWidget);
    expect(find.textContaining('can\'t recover a PIN'), findsOneWidget);
    await tester.tap(find.text('Keep my data, go back'));
    await tester.pump();
    expect(find.text('FlowSafe is locked'), findsOneWidget);
    expect(await store.read(), isNotNull);
  });
}

/// Argon2id runs on a real isolate, which fake time cannot advance.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pump();
  }
}
