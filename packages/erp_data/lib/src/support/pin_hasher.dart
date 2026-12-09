import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Salted PBKDF2-HMAC-SHA256 hashing for local sign-in PINs.
///
/// PINs are never stored in plain text. The iteration count is deliberately
/// high enough to slow offline guessing while keeping Android sign-in snappy.
abstract final class PinHasher {
  static const int iterations = 15000;
  static const int saltBytes = 16;
  static const int keyBytes = 32;

  static String createSalt({Random? random}) {
    final source = random ?? Random.secure();
    final bytes = List<int>.generate(saltBytes, (_) => source.nextInt(256));
    return base64Encode(bytes);
  }

  static String hash({required String pin, required String salt}) {
    final key = utf8.encode(pin);
    final saltBytesValue = base64Decode(salt);
    final hmac = Hmac(sha256, key);
    final block = <int>[...saltBytesValue, 0, 0, 0, 1];
    var u = hmac.convert(block).bytes;
    final result = List<int>.from(u);
    for (var round = 1; round < iterations; round++) {
      u = hmac.convert(u).bytes;
      for (var index = 0; index < result.length; index++) {
        result[index] ^= u[index];
      }
    }
    return base64Encode(result.sublist(0, keyBytes));
  }

  static bool verify({
    required String pin,
    required String salt,
    required String expectedHash,
  }) {
    final actual = hash(pin: pin, salt: salt);
    return _constantTimeEquals(actual, expectedHash);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) {
      return false;
    }
    var difference = 0;
    for (var index = 0; index < a.length; index++) {
      difference |= a.codeUnitAt(index) ^ b.codeUnitAt(index);
    }
    return difference == 0;
  }
}
