import 'package:devlens_desktop/core/pairing/pairing_service.dart';
import 'package:devlens_desktop/core/transport/transport_config.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';

void main() {
  late PairingService service;

  setUp(() {
    service = PairingService(
      config: const TransportConfig(),
      log: Logger('test'),
    );
  });

  tearDown(() => service.dispose());

  SessionHello hello({required String token}) => SessionHello(
        protocolVersion: ProtocolVersion.currentString,
        sdkVersion: '0.1.0',
        deviceId: 'dev-1',
        appId: 'app-1',
        appName: 'Test App',
        appVersion: '1.0.0',
        platform: 'flutter',
        osVersion: 'iOS 17',
        deviceModel: 'iPhone 15',
        sessionRequestId: 'req-1',
        pairingToken: token,
        capabilities: const [],
      );

  group('PairingService', () {
    test('initial state is closed', () {
      expect(service.state, equals(PairingState.closed));
      expect(service.isPairingEnabled, isFalse);
      expect(service.currentToken, isNull);
    });

    test('openPairingWindow moves to open state', () {
      service.openPairingWindow();
      expect(service.state, equals(PairingState.open));
      expect(service.isPairingEnabled, isTrue);
      expect(service.currentToken, isNotNull);
    });

    test('generated token is 64 hex chars', () {
      service.openPairingWindow();
      expect(service.currentToken!.value.length, equals(64));
    });

    test('closePairingWindow clears token', () {
      service.openPairingWindow();
      service.closePairingWindow();
      expect(service.state, equals(PairingState.closed));
      expect(service.currentToken, isNull);
    });

    test('validatePairing returns null with correct token', () {
      service.openPairingWindow();
      final token = service.currentToken!.value;
      final result = service.validatePairing(hello(token: token));
      expect(result, isNull);
    });

    test('validatePairing returns pairingNotEnabled when window closed', () {
      final result = service.validatePairing(hello(token: 'any'));
      expect(result, equals(SessionErrorCodes.pairingNotEnabled));
    });

    test('validatePairing returns invalidPairingToken for wrong token', () {
      service.openPairingWindow();
      final result = service.validatePairing(hello(token: 'wrongtoken'));
      expect(result, equals(SessionErrorCodes.invalidPairingToken));
    });

    test('consumeToken marks token as used', () {
      service.openPairingWindow();
      service.consumeToken();
      expect(service.currentToken!.isUsed, isTrue);
    });

    test('stateStream emits transitions', () async {
      final states = <PairingState>[];
      final sub = service.stateStream.listen(states.add);
      service.openPairingWindow();
      service.closePairingWindow();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(
          states, containsAllInOrder([PairingState.open, PairingState.closed]));
    });
  });
}
