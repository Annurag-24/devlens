import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

class FingerprintCalculator {
  static Future<String> fromPemFile(String certPath) async {
    final pem = await File(certPath).readAsString();
    final der = _pemToDer(pem);
    return _derToFingerprint(der);
  }

  static String fromDer(List<int> der) => _derToFingerprint(der);

  static String _derToFingerprint(List<int> der) {
    final digest = sha256.convert(der);
    return digest.bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join(':')
        .toUpperCase();
  }

  static List<int> _pemToDer(String pem) {
    final lines = pem
        .split('\n')
        .where((l) => !l.startsWith('-----') && l.isNotEmpty)
        .join();
    return base64.decode(lines);
  }
}
