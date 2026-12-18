import 'package:flow_safe/features/app_lock/application/app_lock_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an answer from an earlier session cannot open the app', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final c = container.read(appLockControllerProvider.notifier);
    c.lockWasEnabled(); // unlocked
    c.lockIfEnabled(); // left for a while: new session
    final stale = c.session - 1;
    expect(c.unlocked(stale), isFalse);
    expect(container.read(appLockControllerProvider), LockPhase.locked);
    expect(c.unlocked(c.session), isTrue);
    expect(container.read(appLockControllerProvider), LockPhase.unlocked);
  });

  test('locking again while already locked still ends the old session', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final c = container.read(appLockControllerProvider.notifier);
    c.lockWasEnabled();
    c.lockIfEnabled();
    final before = c.session;
    c.lockIfEnabled();
    expect(c.session, before + 1);
    expect(c.unlocked(before), isFalse);
  });
}
