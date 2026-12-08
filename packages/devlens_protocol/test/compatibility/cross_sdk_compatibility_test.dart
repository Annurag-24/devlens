import 'dart:convert';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

// Cross-SDK protocol compatibility tests.
// These fixtures represent the canonical wire format that all SDKs
// (Flutter, Android, iOS) must produce identically. If this test fails,
// a protocol-breaking change has been introduced.
void main() {
  group('EventEnvelope cross-SDK compatibility', () {
    test('required fields round-trip through JSON', () {
      final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
      final envelope = EventEnvelope(
        protocolVersion: '1.0',
        eventId: 'ev-abc-123',
        sessionId: 'sess-xyz-456',
        deviceId: 'dev-001',
        module: EventModule.network,
        eventType: 'request',
        timestamp: now,
        payload: {'url': 'https://example.com', 'method': 'GET'},
      );

      final json = envelope.toJson();
      final decoded = EventEnvelope.fromJson(json);

      expect(decoded.protocolVersion, '1.0');
      expect(decoded.eventId, 'ev-abc-123');
      expect(decoded.sessionId, 'sess-xyz-456');
      expect(decoded.deviceId, 'dev-001');
      expect(decoded.module, EventModule.network);
      expect(decoded.eventType, 'request');
      expect(decoded.timestamp.millisecondsSinceEpoch, 1700000000000);
      expect(decoded.payload['url'], 'https://example.com');
    });

    test('all EventModule values serialize to known wire strings', () {
      final expected = {
        EventModule.network: 'network',
        EventModule.logs: 'logs',
        EventModule.database: 'database',
        EventModule.performance: 'performance',
        EventModule.device: 'device',
        EventModule.session: 'session',
        EventModule.system: 'system',
      };

      for (final entry in expected.entries) {
        final envelope = EventEnvelope(
          protocolVersion: '1.0',
          eventId: 'ev-1',
          sessionId: 'sess-1',
          deviceId: 'dev-1',
          module: entry.key,
          eventType: 'test',
          timestamp: DateTime.now(),
          payload: {},
        );
        final json = envelope.toJson();
        expect(json['module'], entry.value,
            reason: '${entry.key} must serialize to "${entry.value}"');
      }
    });

    test('correlationId is nullable and round-trips', () {
      final withCorrelation = EventEnvelope(
        protocolVersion: '1.0',
        eventId: 'ev-1',
        sessionId: 'sess-1',
        deviceId: 'dev-1',
        module: EventModule.logs,
        eventType: 'entry',
        timestamp: DateTime.now(),
        payload: {},
        correlationId: 'corr-999',
      );
      expect(EventEnvelope.fromJson(withCorrelation.toJson()).correlationId,
          'corr-999');

      final withoutCorrelation = EventEnvelope(
        protocolVersion: '1.0',
        eventId: 'ev-2',
        sessionId: 'sess-1',
        deviceId: 'dev-1',
        module: EventModule.logs,
        eventType: 'entry',
        timestamp: DateTime.now(),
        payload: {},
      );
      expect(EventEnvelope.fromJson(withoutCorrelation.toJson()).correlationId,
          isNull);
    });

    test('timestamp preserves millisecond precision', () {
      final ts = DateTime.fromMillisecondsSinceEpoch(1700123456789);
      final envelope = EventEnvelope(
        protocolVersion: '1.0',
        eventId: 'ev-ts',
        sessionId: 'sess-1',
        deviceId: 'dev-1',
        module: EventModule.performance,
        eventType: 'frame',
        timestamp: ts,
        payload: {},
      );
      final decoded = EventEnvelope.fromJson(envelope.toJson());
      expect(decoded.timestamp.millisecondsSinceEpoch, 1700123456789);
    });

    test('payload supports nested objects', () {
      final payload = {
        'headers': {
          'Authorization': '[REDACTED]',
          'Content-Type': 'application/json'
        },
        'body': {'key': 'value'},
        'size': 1024,
      };
      final envelope = EventEnvelope(
        protocolVersion: '1.0',
        eventId: 'ev-nested',
        sessionId: 'sess-1',
        deviceId: 'dev-1',
        module: EventModule.network,
        eventType: 'request',
        timestamp: DateTime.now(),
        payload: payload,
      );
      final decoded = EventEnvelope.fromJson(envelope.toJson());
      final headers = decoded.payload['headers'] as Map;
      expect(headers['Authorization'], '[REDACTED]');
      expect(headers['Content-Type'], 'application/json');
      expect(decoded.payload['size'], 1024);
    });
  });

  group('MessageEnvelope cross-SDK compatibility', () {
    SessionHello makeHello({String pairingToken = 'tok123'}) => SessionHello(
          sdkVersion: '0.1.0',
          protocolVersion: '1.0.0',
          deviceId: 'dev-abc',
          appId: 'com.example.app',
          appName: 'TestApp',
          appVersion: '1.0.0',
          platform: 'android',
          osVersion: '14',
          deviceModel: 'Pixel 8',
          sessionRequestId: 'req-1',
          pairingToken: pairingToken,
        );

    test('session_hello serializes to known wire format', () {
      final hello = makeHello();
      final json = hello.toJson();
      expect(json['sdkVersion'], '0.1.0');
      expect(json['protocolVersion'], '1.0.0');
      expect(json['deviceId'], 'dev-abc');
      expect(json['pairingToken'], 'tok123');
      expect(json['appId'], 'com.example.app');
      expect(json['platform'], 'android');
    });

    test('session_ack serializes rejected result with error code', () {
      final ack = SessionAck(
        result: SessionAckResult.rejected,
        desktopInstanceId: 'desktop-1',
        negotiatedProtocolVersion: '1.0.0',
        serverTimestamp: DateTime.now(),
        errorCode: SessionErrorCodes.invalidPairingToken,
        errorMessage: 'Token mismatch',
      );
      final json = ack.toJson();
      expect(json['result'], 'rejected');
      expect(json['errorCode'], 'INVALID_PAIRING_TOKEN');
      expect(json['errorMessage'], 'Token mismatch');
    });

    test('session_ack accepted has null errorCode', () {
      final ack = SessionAck(
        result: SessionAckResult.accepted,
        sessionId: 'sess-1',
        desktopInstanceId: 'desktop-1',
        negotiatedProtocolVersion: '1.0.0',
        serverTimestamp: DateTime.now(),
      );
      final json = ack.toJson();
      expect(json['result'], 'accepted');
      expect(json.containsKey('errorCode'), isFalse);
    });

    test('session_hello JSON encoding is deterministic for same inputs', () {
      final hello = makeHello();
      final enc1 = jsonEncode(hello.toJson());
      final enc2 = jsonEncode(hello.toJson());
      expect(enc1, enc2);
    });
  });

  group('Protocol version contract', () {
    test('current protocol version is 1.0.0', () {
      expect(ProtocolVersion.currentString, '1.0.0');
      expect(ProtocolVersion.current.major, 1);
      expect(ProtocolVersion.current.minor, 0);
    });

    test('EventEnvelope parses future major version without throwing', () {
      final json = {
        'protocolVersion': '99.0.0',
        'eventId': 'ev-1',
        'sessionId': 's-1',
        'deviceId': 'd-1',
        'module': 'network',
        'eventType': 'request',
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'payload': <String, dynamic>{},
      };
      // fromJson should not throw on unknown version; version mismatch
      // detection is at the transport layer. The envelope must still parse.
      final envelope = EventEnvelope.fromJson(json);
      expect(envelope.protocolVersion, '99.0.0');
    });
  });
}
