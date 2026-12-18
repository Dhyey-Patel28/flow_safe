import 'package:flow_safe/services/security/app_lock_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late InMemoryAppLockStore store;
  late DateTime clock;
  late AppLockService service;

  AppLockService make() => AppLockService(
    store: store,
    memoryKiB: 1024,
    passes: 1,
    now: () => clock,
  );

  setUp(() {
    store = InMemoryAppLockStore();
    clock = DateTime(2026, 12, 18, 9);
    service = make();
  });

  Future<void> wrongTimes(int n) async {
    for (var i = 0; i < n; i++) {
      await service.verify('000001');
    }
  }

  test('a set PIN unlocks, a different one does not', () async {
    expect(await service.isEnabled(), isFalse);
    await service.setPin('483920');
    expect(await service.isEnabled(), isTrue);
    expect((await service.verify('483920')).outcome, UnlockOutcome.unlocked);
    final wrong = await service.verify('483921');
    expect(wrong.outcome, UnlockOutcome.wrong);
    expect(wrong.triesLeft, 4);
  });

  test('the stored record never contains the PIN', () async {
    await service.setPin('483920');
    expect(store.record!.encode(), isNot(contains('483920')));
  });

  test('five wrong PINs start a wait, and the right PIN waits too', () async {
    await service.setPin('483920');
    await wrongTimes(4);
    final fifth = await service.verify('000001');
    expect(fifth.outcome, UnlockOutcome.waiting);
    expect(fifth.until, clock.add(const Duration(seconds: 30)));

    // During the wait even the right PIN is refused and costs nothing.
    final during = await service.verify('483920');
    expect(during.outcome, UnlockOutcome.waiting);
    expect(store.record!.failedAttempts, 5);

    clock = clock.add(const Duration(seconds: 31));
    expect((await service.verify('483920')).outcome, UnlockOutcome.unlocked);
    expect(store.record!.failedAttempts, 0);
    expect(store.record!.lockedUntilMs, isNull);
  });

  test('waits grow with each further wrong PIN', () async {
    await service.setPin('483920');
    await wrongTimes(5);
    clock = clock.add(const Duration(seconds: 31));
    final sixth = await service.verify('000001');
    expect(sixth.until, clock.add(const Duration(minutes: 1)));
    expect(AppLockService.waitAfter(9), AppLockService.longestWait);
    expect(AppLockService.waitAfter(50), AppLockService.longestWait);
  });

  test('failed tries survive closing the app', () async {
    await service.setPin('483920');
    await wrongTimes(3);
    final reopened = make();
    final next = await reopened.verify('000001');
    expect(next.triesLeft, 1);
  });

  test('a clock set far ahead can never lock someone out for long', () async {
    await service.setPin('483920');
    await wrongTimes(5);
    store.record = store.record!.copyWith(
      lockedUntilMs: clock
          .add(const Duration(days: 400))
          .millisecondsSinceEpoch,
    );
    final r = await service.verify('483920');
    expect(r.outcome, UnlockOutcome.waiting);
    expect(r.until!.difference(clock), AppLockService.longestWait);
  });

  test('two quick checks both count', () async {
    await service.setPin('483920');
    await Future.wait([service.verify('000001'), service.verify('000002')]);
    expect(store.record!.failedAttempts, 2);
  });

  test('a new PIN resets tries and fingerprint unlock', () async {
    await service.setPin('483920');
    await service.setBiometric(true);
    await wrongTimes(2);
    await service.setPin('719304');
    expect(store.record!.failedAttempts, 0);
    expect(store.record!.biometric, isFalse);
    expect((await service.verify('719304')).outcome, UnlockOutcome.unlocked);
    expect((await service.verify('483920')).outcome, UnlockOutcome.wrong);
  });

  test('fingerprint unlock cannot be set without a PIN', () async {
    await service.setBiometric(true);
    expect(store.record, isNull);
  });

  test('remove deletes the lock', () async {
    await service.setPin('483920');
    await service.remove();
    expect(await service.isEnabled(), isFalse);
    await expectLater(
      service.verify('483920'),
      throwsA(isA<AppLockStorageException>()),
    );
  });

  test('a lock record that vanishes is closed, not open', () async {
    await service.setPin('483920');
    store.record = null; // lost without anyone turning the lock off
    await expectLater(
      service.verify('anything'),
      throwsA(isA<AppLockStorageException>()),
    );
    await expectLater(
      service.isEnabled(),
      throwsA(isA<AppLockStorageException>()),
    );
  });

  test('a wait set by a far-future clock is shortened and saved', () async {
    await service.setPin('483920');
    store.record = store.record!.copyWith(
      failedAttempts: 5,
      lockedUntilMs: DateTime(2030).millisecondsSinceEpoch,
    );
    final r = await service.verify('483920');
    expect(r.outcome, UnlockOutcome.waiting);
    final saved = DateTime.fromMillisecondsSinceEpoch(
      store.record!.lockedUntilMs!,
    );
    expect(
      saved.difference(service.now()) <= AppLockService.longestWait,
      isTrue,
    );
  });

  test('unreadable or damaged storage is an error, never "no lock"', () async {
    await service.setPin('483920');
    store.failing = true;
    await expectLater(
      service.isEnabled(),
      throwsA(isA<AppLockStorageException>()),
    );
    expect(
      () => AppLockRecord.decode('{"v":1}'),
      throwsA(isA<AppLockStorageException>()),
    );
    expect(
      () => AppLockRecord.decode('not json'),
      throwsA(isA<AppLockStorageException>()),
    );
  });

  test('weak or malformed PINs are refused', () {
    for (final bad in [
      '111111',
      '123456',
      '654321',
      '121212',
      '123123',
      '12345',
      '1234567',
      'abcdef',
      '',
    ]) {
      expect(AppLockService.problemWith(bad), isNotNull, reason: bad);
    }
    expect(AppLockService.problemWith('483920'), isNull);
    expect(() => service.setPin('111111'), throwsArgumentError);
  });
}
