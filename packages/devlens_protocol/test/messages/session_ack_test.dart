import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('SessionAck', () {
    final ts = DateTime.utc(2024, 6, 1, 12, 0, 0);

    test('accepted round-trips through JSON', () {
      final ack = SessionAck(
        result: SessionAckResult.accepted,
        sessionId: 'sess-001',
        desktopInstanceId: 'desk-abc',
        negotiatedProtocolVersion: '1.0.0',
        acceptedCapabilities: const ['network'],
        serverTimestamp: ts,
      );
      final restored = SessionAck.fromJson(ack.toJson());
      expect(restored.result, equals(SessionAckResult.accepted));
      expect(restored.sessionId, equals('sess-001'));
      expect(restored.acceptedCapabilities, equals(['network']));
      expect(restored.errorCode, isNull);
    });

    test('rejected round-trips through JSON', () {
      final ack = SessionAck(
        result: SessionAckResult.rejected,
        desktopInstanceId: 'desk-abc',
        negotiatedProtocolVersion: '1.0.0',
        serverTimestamp: ts,
        errorCode: SessionErrorCodes.invalidPairingToken,
        errorMessage: 'Invalid token',
      );
      final restored = SessionAck.fromJson(ack.toJson());
      expect(restored.result, equals(SessionAckResult.rejected));
      expect(restored.sessionId, isNull);
      expect(restored.errorCode, equals(SessionErrorCodes.invalidPairingToken));
    });
  });

  group('SessionErrorCodes', () {
    test('defines required constants', () {
      expect(SessionErrorCodes.unsupportedProtocol, isNotEmpty);
      expect(SessionErrorCodes.invalidPairingToken, isNotEmpty);
      expect(SessionErrorCodes.expiredPairingToken, isNotEmpty);
      expect(SessionErrorCodes.pairingNotEnabled, isNotEmpty);
      expect(SessionErrorCodes.internalError, isNotEmpty);
    });
  });
}
