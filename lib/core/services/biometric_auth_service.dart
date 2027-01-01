import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

enum BiometricOutcome {
  authenticated,
  unavailable,
  failedOrCancelled,
}

class BiometricAuthService {
  static final LocalAuthentication _auth = LocalAuthentication();

  static Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      if (!canCheck && !isSupported) return false;
      final available = await _auth.getAvailableBiometrics();
      return available.isNotEmpty || isSupported;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<BiometricOutcome> authenticate({
    String reason = 'Verify Store Owner identity to authorize stock consumption',
  }) async {
    try {
      final available = await isBiometricAvailable();
      if (!available) return BiometricOutcome.unavailable;

      final success = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
      return success ? BiometricOutcome.authenticated : BiometricOutcome.failedOrCancelled;
    } on PlatformException {
      return BiometricOutcome.unavailable;
    } catch (_) {
      return BiometricOutcome.unavailable;
    }
  }
}
