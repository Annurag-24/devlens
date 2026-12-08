import 'dart:math';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';

import 'package:devlens_desktop/core/pairing/pairing_service.dart';
import 'package:devlens_desktop/core/pairing/pairing_token.dart';
import 'package:devlens_desktop/core/transport/transport_config.dart';

void main() {
  group('PairingToken security', () {
    PairingToken makeToken({int ttlSeconds = 300}) {
      return PairingToken(
        value: _secureHex(32),
        expiresAt: DateTime.now().add(Duration(seconds: ttlSeconds)),
      );
    }

    test('token value is 64 hex characters (32 bytes)', () {
      for (var i = 0; i < 20; i++) {
        final svc = PairingService(
          config: const TransportConfig(pairingTokenExpirySeconds: 300),
          log: Logger('test'),
        );
        final tok = svc.generateToken();
        expect(tok.value.length, 64,
            reason: 'Token must be 32 bytes = 64 hex chars');
        expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(tok.value), isTrue,
            reason: 'Token must be lowercase hex');
        svc.dispose();
      }
    });

    test('two generated tokens are always distinct', () {
      final seen = <String>{};
      for (var i = 0; i < 50; i++) {
        final svc = PairingService(
          config: const TransportConfig(pairingTokenExpirySeconds: 300),
          log: Logger('test'),
        );
        final tok = svc.generateToken();
        expect(seen.contains(tok.value), isFalse,
            reason: 'Token $i must be unique');
        seen.add(tok.value);
        svc.dispose();
      }
    });

    test('matches returns false for wrong token (single char diff)', () {
      final tok = makeToken();
      final wrong = _flipChar(tok.value);
      expect(tok.matches(wrong), isFalse);
    });

    test('matches returns false for empty string', () {
      final tok = makeToken();
      expect(tok.matches(''), isFalse);
    });

    test('matches returns false for all-zeros token', () {
      final tok = makeToken();
      final zeros = '0' * 64;
      expect(tok.matches(zeros), isFalse);
    });

    test('matches returns true only for exact value', () {
      final tok = makeToken();
      expect(tok.matches(tok.value), isTrue);
    });

    test('expired token is not valid', () {
      final tok = PairingToken(
        value: _secureHex(32),
        expiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
      );
      expect(tok.isExpired, isTrue);
      expect(tok.isValid, isFalse);
    });

    test('used token is not valid', () {
      final tok = PairingToken(
        value: _secureHex(32),
        expiresAt: DateTime.now().add(const Duration(seconds: 300)),
      );
      final used = tok.markUsed();
      expect(used.isUsed, isTrue);
      expect(used.isValid, isFalse);
    });

    test('markUsed preserves original value and expiry', () {
      final tok = makeToken();
      final used = tok.markUsed();
      expect(used.value, tok.value);
      expect(used.expiresAt, tok.expiresAt);
      expect(used.usedAt, isNotNull);
    });

    test('original token is immutable after markUsed', () {
      final tok = makeToken();
      tok.markUsed();
      expect(tok.isUsed, isFalse,
          reason: 'Original PairingToken must not be mutated by markUsed');
    });
  });

  group('PairingService security', () {
    late PairingService svc;

    setUp(() {
      svc = PairingService(
        config: const TransportConfig(pairingTokenExpirySeconds: 300),
        log: Logger('test'),
      );
    });

    tearDown(() => svc.dispose());

    test('validatePairing fails when window is closed', () {
      final hello = _makeHello('anytoken');
      final err = svc.validatePairing(hello);
      expect(err, isNotNull);
    });

    test('validatePairing fails with wrong token', () {
      svc.openPairingWindow();
      final hello = _makeHello('wrong-token-value');
      final err = svc.validatePairing(hello);
      expect(err, isNotNull);
    });

    test('validatePairing succeeds with correct token', () {
      svc.openPairingWindow();
      final tok = svc.currentToken!;
      final hello = _makeHello(tok.value);
      final err = svc.validatePairing(hello);
      expect(err, isNull);
    });

    test('token cannot be reused after consumeToken', () {
      svc.openPairingWindow();
      final tok = svc.currentToken!;
      final hello = _makeHello(tok.value);

      expect(svc.validatePairing(hello), isNull);
      svc.consumeToken();

      final err2 = svc.validatePairing(hello);
      expect(err2, isNotNull,
          reason: 'Replay of consumed token must be rejected');
    });

    test('closePairingWindow clears current token', () {
      svc.openPairingWindow();
      expect(svc.currentToken, isNotNull);
      svc.closePairingWindow();
      expect(svc.currentToken, isNull);
    });

    test('new generateToken replaces old token', () {
      svc.openPairingWindow();
      final tok1 = svc.currentToken!.value;
      svc.generateToken();
      final tok2 = svc.currentToken!.value;
      expect(tok1, isNot(tok2));
    });
  });
}

String _secureHex(int bytes) {
  final rng = Random.secure();
  return List<int>.generate(bytes, (_) => rng.nextInt(256))
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
}

String _flipChar(String s) {
  final buf = s.split('');
  buf[0] = buf[0] == '0' ? '1' : '0';
  return buf.join();
}

SessionHello _makeHello(String pairingToken) => SessionHello(
      protocolVersion: '1.0.0',
      sdkVersion: '0.1.0',
      deviceId: 'dev-test',
      appId: 'com.example',
      appName: 'Test',
      appVersion: '1.0',
      platform: 'flutter',
      osVersion: '1',
      deviceModel: 'Phone',
      sessionRequestId: 'req-1',
      pairingToken: pairingToken,
    );
