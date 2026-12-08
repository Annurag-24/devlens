import 'dart:convert';
import 'dart:io';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

Map<String, dynamic> _loadFixture(String name) {
  final file = File('test/fixtures/$name');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

void main() {
  group('Protocol fixture — session_hello', () {
    test('round-trips through SessionHello', () {
      final fixture = _loadFixture('session_hello.json');
      final hello =
          SessionHello.fromJson(fixture['payload'] as Map<String, dynamic>);
      final roundTrip = hello.toJson();
      expect(roundTrip['protocolVersion'], equals('1.0.0'));
      expect(roundTrip['platform'], equals('android'));
      expect(roundTrip['capabilities'], equals(['network', 'logs']));
    });

    test('validate() passes for fixture', () {
      final fixture = _loadFixture('session_hello.json');
      final hello =
          SessionHello.fromJson(fixture['payload'] as Map<String, dynamic>);
      expect(hello.validate(), isEmpty);
    });
  });

  group('Protocol fixture — session_ack_success', () {
    test('round-trips through SessionAck accepted', () {
      final fixture = _loadFixture('session_ack_success.json');
      final ack =
          SessionAck.fromJson(fixture['payload'] as Map<String, dynamic>);
      expect(ack.result, equals(SessionAckResult.accepted));
      expect(ack.sessionId, equals('sess-test-001'));
      expect(ack.negotiatedProtocolVersion, equals('1.0.0'));
    });

    test('re-serializes to same keys', () {
      final fixture = _loadFixture('session_ack_success.json');
      final ack =
          SessionAck.fromJson(fixture['payload'] as Map<String, dynamic>);
      final json = ack.toJson();
      expect(json['result'], equals('accepted'));
      expect(json.containsKey('errorCode'), isFalse);
    });
  });

  group('Protocol fixture — session_ack_error', () {
    test('parses rejected ack', () {
      final fixture = _loadFixture('session_ack_error.json');
      final ack =
          SessionAck.fromJson(fixture['payload'] as Map<String, dynamic>);
      expect(ack.result, equals(SessionAckResult.rejected));
      expect(ack.errorCode, equals('INVALID_PAIRING_TOKEN'));
      expect(ack.sessionId, isNull);
    });
  });

  group('Protocol fixture — event_envelope_network', () {
    test('round-trips through EventEnvelope', () {
      final fixture = _loadFixture('event_envelope_network.json');
      final envelope = EventEnvelope.fromJson(fixture);
      expect(envelope.module, equals(EventModule.network));
      expect(envelope.eventType, equals(NetworkEventType.requestStarted));
      expect(envelope.correlationId, isNull);

      final roundTrip = EventEnvelope.fromJson(envelope.toJson());
      expect(roundTrip.sessionId, equals(envelope.sessionId));
      expect(roundTrip.deviceId, equals(envelope.deviceId));
    });

    test('payload round-trips through NetworkRequestEvent', () {
      final fixture = _loadFixture('event_envelope_network.json');
      final envelope = EventEnvelope.fromJson(fixture);
      final req = NetworkRequestEvent.fromJson(envelope.payload);
      expect(req.method, equals('GET'));
      expect(req.host, equals('api.example.com'));
      expect(req.captureAdapter, equals('okhttp'));
    });
  });

  group('Protocol fixture — event_envelope_log', () {
    test('round-trips through EventEnvelope', () {
      final fixture = _loadFixture('event_envelope_log.json');
      final envelope = EventEnvelope.fromJson(fixture);
      expect(envelope.module, equals(EventModule.logs));
      expect(envelope.correlationId, equals('corr-checkout-001'));

      final roundTrip = EventEnvelope.fromJson(envelope.toJson());
      expect(roundTrip.correlationId, equals('corr-checkout-001'));
    });

    test('payload round-trips through LogEvent', () {
      final fixture = _loadFixture('event_envelope_log.json');
      final envelope = EventEnvelope.fromJson(fixture);
      final log = LogEvent.fromJson(envelope.payload);
      expect(log.level, equals(DevLensLogLevel.info));
      expect(log.message, equals('Checkout started'));
      expect(log.extra?['cartItems'], equals(3));
    });
  });

  group('Protocol fixture — device_info_event', () {
    test('round-trips through EventEnvelope', () {
      final fixture = _loadFixture('device_info_event.json');
      final envelope = EventEnvelope.fromJson(fixture);
      expect(envelope.module, equals(EventModule.device));
      expect(envelope.eventType, equals(DeviceEventType.deviceInfo));
    });

    test('payload round-trips through DeviceInfoEvent', () {
      final fixture = _loadFixture('device_info_event.json');
      final envelope = EventEnvelope.fromJson(fixture);
      final device = DeviceInfoEvent.fromJson(envelope.payload);
      expect(device.platform, equals('android'));
      expect(device.manufacturer, equals('Google'));
      expect(device.buildMode, equals('debug'));
      expect(device.validate(), isEmpty);

      final roundTrip = DeviceInfoEvent.fromJson(device.toJson());
      expect(roundTrip.model, equals(device.model));
      expect(roundTrip.timezone, equals(device.timezone));
    });
  });
}
