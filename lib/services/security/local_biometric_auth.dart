import 'package:local_auth/local_auth.dart';

import 'biometric_auth.dart';

/// Fingerprint/face check through the phone's own system dialog. Biometrics
/// only: the phone's separate screen-lock PIN is deliberately not accepted
/// here, so FlowSafe's PIN stays the one fallback.
///
/// Nothing is sent anywhere. The check happens inside the operating system,
/// which only tells FlowSafe "yes" or "no".
class LocalBiometricAuth implements BiometricAuth {
  LocalBiometricAuth([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isAvailable() async {
    try {
      if (!await _auth.canCheckBiometrics) return false;
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      // Cancelled, timed out, locked out, no hardware, no plugin: all just
      // "not this way". The PIN is always there.
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
      );
    } catch (_) {
      // Cancelled, timed out, locked out, no hardware, no plugin: all just
      // "not this way". The PIN is always there.
      return false;
    }
  }
}
