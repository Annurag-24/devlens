import 'dart:convert';

import 'package:crypto/crypto.dart';

class PairingToken {
  const PairingToken({
    required this.value,
    required this.expiresAt,
    this.usedAt,
  });

  final String value;
  final DateTime expiresAt;
  final DateTime? usedAt;

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isUsed => usedAt != null;
  bool get isValid => !isExpired && !isUsed;

  // Constant-time comparison to prevent timing attacks
  bool matches(String candidate) {
    final a = utf8.encode(value);
    final b = utf8.encode(candidate);
    if (a.length != b.length) return false;
    // XOR all bytes; result is 0 only if identical
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    // Use hmac equality as an additional hardening measure
    final hmacA = Hmac(sha256, a).convert(a);
    final hmacB = Hmac(sha256, a).convert(b);
    return diff == 0 && hmacA.toString() == hmacB.toString();
  }

  PairingToken markUsed() => PairingToken(
        value: value,
        expiresAt: expiresAt,
        usedAt: DateTime.now(),
      );
}
