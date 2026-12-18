/// Fingerprint or face unlock, as a convenience on top of the PIN.
///
/// The PIN always works. This only ever *opens the screen lock*; it protects
/// no keys and unlocks no data by itself.
abstract class BiometricAuth {
  /// True when this phone has a fingerprint or face enrolled and usable.
  Future<bool> isAvailable();

  /// Asks the system to check the person. False when cancelled, failed or
  /// unavailable. Never throws.
  Future<bool> authenticate(String reason);
}

/// Used when no biometric support is wired in (and in tests).
class NoBiometricAuth implements BiometricAuth {
  const NoBiometricAuth();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<bool> authenticate(String reason) async => false;
}

/// Test double with a scripted answer.
class FakeBiometricAuth implements BiometricAuth {
  FakeBiometricAuth({this.available = true, this.succeeds = true});

  bool available;
  bool succeeds;
  int prompts = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String reason) async {
    prompts++;
    return available && succeeds;
  }
}
