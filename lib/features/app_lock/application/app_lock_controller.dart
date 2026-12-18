import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';

/// Where the lock stands right now.
enum LockPhase {
  /// Still reading whether a lock exists. Content stays hidden.
  checking,

  /// No lock is set up.
  off,

  /// A lock exists and the app is waiting for the PIN.
  locked,

  /// A lock exists and has been opened since the app was last left.
  unlocked,

  /// The lock could not be read. Content stays hidden rather than guessing.
  unavailable,
}

final appLockControllerProvider =
    NotifierProvider<AppLockController, LockPhase>(AppLockController.new);

class AppLockController extends Notifier<LockPhase> {
  /// Counts each time the lock closes. A PIN or fingerprint answer that
  /// started in an earlier session is ignored, so a slow answer can never
  /// open the app after it was left.
  int session = 0;

  /// True while "erase everything" runs, so leaving and returning cannot
  /// replace the screen that is doing it.
  bool erasing = false;

  @override
  LockPhase build() {
    Future.microtask(refresh);
    return LockPhase.checking;
  }

  /// Reads the stored lock. At launch an existing lock means "locked".
  Future<void> refresh() async {
    try {
      final enabled = await ref.read(appLockServiceProvider).isEnabled();
      state = enabled ? LockPhase.locked : LockPhase.off;
    } catch (_) {
      state = LockPhase.unavailable;
    }
  }

  Future<void> retry() async {
    state = LockPhase.checking;
    await refresh();
  }

  /// Opens the app, but only for the session the answer was asked in.
  /// Returns false when that session is over.
  bool unlocked(int forSession) {
    if (forSession != session || state != LockPhase.locked) return false;
    state = LockPhase.unlocked;
    return true;
  }

  /// Locks again if a lock is set up (used when the app was left too long).
  /// Always starts a new session, which also clears any half-typed PIN.
  void lockIfEnabled() {
    if (erasing) return;
    if (state == LockPhase.unlocked || state == LockPhase.locked) {
      session++;
      state = LockPhase.locked;
    }
  }

  /// A lock was just set up from Settings by someone who knows the PIN.
  void lockWasEnabled() {
    session++;
    state = LockPhase.unlocked;
  }

  void lockWasRemoved() {
    erasing = false;
    session++;
    state = LockPhase.off;
  }
}
