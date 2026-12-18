import 'dart:async';

import 'package:flow_safe/app/providers.dart';
import 'package:flow_safe/app/settings_sync.dart';
import 'package:flow_safe/data/models/app_settings.dart';
import 'package:flow_safe/data/repositories_memory/in_memory_settings_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The router and screens read settings from a stream that can trail the
/// database. These tests delay that stream on purpose.
void main() {
  late InMemorySettingsRepository stored;
  late StreamController<AppSettings> stream;
  late WidgetRef capturedRef;

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(stored),
          appSettingsProvider.overrideWith((ref) => stream.stream),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            capturedRef = ref;
            return const SizedBox();
          },
        ),
      ),
    );
  }

  setUp(() {
    stored = InMemorySettingsRepository();
    stream = StreamController<AppSettings>();
  });
  tearDown(() async {
    await stored.dispose();
    await stream.close();
  });

  testWidgets('waits until the stream shows what the database holds', (
    tester,
  ) async {
    await stored.update(const AppSettings(onboardingCompleted: true));
    await pumpApp(tester);
    stream.add(const AppSettings()); // stale: not yet completed

    var finished = false;
    final result = waitForSettingsToSettle(capturedRef).then((v) {
      finished = true;
      return v;
    });
    await tester.pump(const Duration(milliseconds: 50));
    expect(finished, isFalse, reason: 'must not settle on a stale value');

    stream.add(const AppSettings(onboardingCompleted: true));
    await tester.pump(const Duration(milliseconds: 50));
    expect(await result, isTrue);
  });

  testWidgets('reports false, without throwing, when the stream never catches '
      'up', (tester) async {
    await stored.update(const AppSettings(onboardingCompleted: true));
    await pumpApp(tester);
    stream.add(const AppSettings());

    final result = waitForSettingsToSettle(
      capturedRef,
      timeout: const Duration(milliseconds: 200),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(await result, isFalse);
  });

  testWidgets('an unfinished setup settles on "not completed"', (tester) async {
    await pumpApp(tester); // database says not completed
    stream.add(const AppSettings());
    final result = waitForSettingsToSettle(capturedRef);
    await tester.pump(const Duration(milliseconds: 50));
    expect(await result, isTrue);
  });
}
