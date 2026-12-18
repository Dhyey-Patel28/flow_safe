import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Waits until [appSettingsProvider], which the router and several screens
/// use to decide where to go, shows whether setup is finished the same way
/// the database does.
///
/// Settings are written to the database first and reach the provider a
/// moment later. Navigating in that gap can send the person back to the
/// introduction after a successful restore. Returns false if the provider
/// had not caught up in time; the data itself is already saved either way.
Future<bool> waitForSettingsToSettle(
  WidgetRef ref, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final stored = await ref.read(settingsRepositoryProvider).read();
  final settled = Completer<void>();
  final sub = ref.listenManual(appSettingsProvider, (_, next) {
    if (next.value?.onboardingCompleted == stored.onboardingCompleted &&
        !settled.isCompleted) {
      settled.complete();
    }
  }, fireImmediately: true);
  try {
    await settled.future.timeout(timeout);
    return true;
  } on TimeoutException {
    return false;
  } finally {
    sub.close();
  }
}
