import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PinService {
  static const _pinHashKey = 'owner_pin_hash';
  static const _pinSaltKey = 'owner_pin_salt';
  static const _legacyPinKey = 'owner_pin';
  static const _defaultPin = '1234';

  final FlutterSecureStorage _storage;

  PinService([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  /// Cryptographic SHA-256 hash of a PIN using a random salt
  static String hashPin(String pin, String salt) {
    final bytes = utf8.encode('$salt:$pin');
    return sha256.convert(bytes).toString();
  }

  /// Generate cryptographically secure random salt
  static String generateSalt() {
    final random = Random.secure();
    final values = List<int>.generate(16, (i) => random.nextInt(256));
    return base64UrlEncode(values);
  }

  /// Verify entered PIN against stored salted hash (with legacy migration)
  Future<bool> verifyPin(String input) async {
    try {
      final storedHash = await _storage.read(key: _pinHashKey);
      final storedSalt = await _storage.read(key: _pinSaltKey);

      if (storedHash != null && storedSalt != null) {
        final computedHash = hashPin(input.trim(), storedSalt);
        return computedHash == storedHash;
      }

      // Check legacy plain-text PIN and migrate if present
      final legacyPin = await _storage.read(key: _legacyPinKey);
      final effectiveLegacy = (legacyPin != null && legacyPin.isNotEmpty) ? legacyPin : _defaultPin;

      if (input.trim() == effectiveLegacy.trim()) {
        // Migrate to salted hash immediately
        final newSalt = generateSalt();
        final newHash = hashPin(effectiveLegacy, newSalt);
        await _storage.write(key: _pinHashKey, value: newHash);
        await _storage.write(key: _pinSaltKey, value: newSalt);
        await _storage.delete(key: _legacyPinKey);
        return true;
      }

      return false;
    } catch (_) {
      return input.trim() == _defaultPin;
    }
  }

  /// Check if the stored PIN is still the default '1234'
  Future<bool> isUsingDefaultPin() async {
    return verifyPin(_defaultPin);
  }

  /// Update PIN with new salted hash
  Future<bool> changePin({
    required String oldPin,
    required String newPin,
  }) async {
    if (newPin.length != 4 || int.tryParse(newPin) == null) {
      return false;
    }

    final isValid = await verifyPin(oldPin);
    if (!isValid) return false;

    final newSalt = generateSalt();
    final newHash = hashPin(newPin, newSalt);
    await _storage.write(key: _pinHashKey, value: newHash);
    await _storage.write(key: _pinSaltKey, value: newSalt);
    await _storage.delete(key: _legacyPinKey);
    return true;
  }

  /// Reset PIN to default '1234' with fresh salt
  Future<void> resetToDefault() async {
    final salt = generateSalt();
    final hash = hashPin(_defaultPin, salt);
    await _storage.write(key: _pinHashKey, value: hash);
    await _storage.write(key: _pinSaltKey, value: salt);
    await _storage.delete(key: _legacyPinKey);
  }
}
