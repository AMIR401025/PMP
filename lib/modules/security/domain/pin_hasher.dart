import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Cryptographic helper for salted SHA-256 passcode hashing and constant-time
/// verification.
class PinHasher {
  const PinHasher._();

  static final Random _secureRandom = Random.secure();
  static final RegExp _pinPattern = RegExp(r'^\d{4,6}$');

  /// Validates that [pin] consists of 4 to 6 ASCII digits.
  static bool isValidPinFormat(String pin) => _pinPattern.hasMatch(pin);

  /// Generates a 16-byte cryptographically random hex salt.
  static String generateSalt() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Computes `SHA-256("$salt:$pin")` as a lowercase hex digest.
  static String hashPin({required String pin, required String salt}) {
    if (!isValidPinFormat(pin)) {
      throw ArgumentError('PIN must be 4 to 6 digits.');
    }
    if (salt.isEmpty) {
      throw ArgumentError('Salt must not be empty.');
    }
    final bytes = utf8.encode('$salt:$pin');
    return sha256.convert(bytes).toString();
  }

  /// Verifies [candidatePin] against [expectedHash] using constant-time compare.
  static bool verifyPin({
    required String candidatePin,
    required String salt,
    required String expectedHash,
  }) {
    if (!isValidPinFormat(candidatePin) ||
        salt.isEmpty ||
        expectedHash.isEmpty) {
      return false;
    }
    final candidateHash = hashPin(pin: candidatePin, salt: salt);
    return _constantTimeEquals(candidateHash, expectedHash);
  }

  static bool _constantTimeEquals(String a, String b) {
    final aBytes = utf8.encode(a);
    final bBytes = utf8.encode(b);
    if (aBytes.length != bBytes.length) return false;
    var diff = 0;
    for (var i = 0; i < aBytes.length; i++) {
      diff |= aBytes[i] ^ bBytes[i];
    }
    return diff == 0;
  }
}
