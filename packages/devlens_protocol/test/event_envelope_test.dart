import 'dart:convert';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('EventEnvelope', () {
    late EventEnvelope envelope;

    setUp(() {
      envelope = EventEnvelope(
        protocolVersion: '1.0.0',
        sessionId: 'session-123',
        deviceId: 'device-abc',
        eventId: 'evt-001',
        module: EventModule.network,
        eventType: 'request',
        timestamp: DateTime.utc(2024, 1, 1, 12, 0, 0),
        payload: {'url': 'https://example.com'},
      );
    });

    test('serializes to JSON correctly', () {
      final json = envelope.toJson();
      expect(json['protocolVersion'], equals('1.0.0'));
      expect(json['sessionId'], equals('session-123'));
      expect(json['deviceId'], equals('device-abc'));
      expect(json['eventId'], equals('evt-001'));
      expect(json['module'], equals('network'));
      expect(json['eventType'], equals('request'));
      expect(json['correlationId'], isNull);
    });

    test('round-trips through JSON', () {
      final json = envelope.toJson();
      final restored = EventEnvelope.fromJson(json);
      expect(restored.protocolVersion, equals(envelope.protocolVersion));
      expect(restored.sessionId, equals(envelope.sessionId));
      expect(restored.deviceId, equals(envelope.deviceId));
      expect(restored.eventId, equals(envelope.eventId));
      expect(restored.module, equals(envelope.module));
      expect(restored.eventType, equals(envelope.eventType));
    });
  });

  group('EventSerializer', () {
    test('serializes and deserializes envelope', () {
      final envelope = EventEnvelope(
        protocolVersion: '1.0.0',
        sessionId: 'session-456',
        deviceId: 'device-xyz',
        eventId: 'evt-002',
        correlationId: 'corr-001',
        module: EventModule.logs,
        eventType: 'log.entry',
        timestamp: DateTime.utc(2024, 6, 15, 8, 30, 0),
        payload: {'level': 'info', 'message': 'App started'},
      );

      final serialized = EventSerializer.serialize(envelope);
      final deserialized = EventSerializer.deserialize(serialized);

      expect(deserialized.correlationId, equals('corr-001'));
      expect(deserialized.module, equals(EventModule.logs));
      expect(deserialized.payload['message'], equals('App started'));
    });

    test('tryDeserialize returns null for invalid JSON', () {
      expect(EventSerializer.tryDeserialize('not json'), isNull);
    });
  });

  group('EventValidator', () {
    EventEnvelope validEnvelope() => EventEnvelope(
          protocolVersion: '1.0.0',
          sessionId: 'session-123',
          deviceId: 'device-abc',
          eventId: 'evt-001',
          module: EventModule.network,
          eventType: 'request',
          timestamp: DateTime.now(),
          payload: {},
        );

    test('passes valid envelope', () {
      expect(
          EventValidator.validate(validEnvelope()), isA<ValidationSuccess>());
    });

    test('fails empty sessionId', () {
      final e = EventEnvelope(
        protocolVersion: '1.0.0',
        sessionId: '',
        deviceId: 'device-abc',
        eventId: 'evt-001',
        module: EventModule.network,
        eventType: 'request',
        timestamp: DateTime.now(),
        payload: {},
      );
      final result = EventValidator.validate(e);
      expect(result, isA<ValidationFailure>());
    });

    test('fails incompatible protocol version', () {
      final e = EventEnvelope(
        protocolVersion: '2.0.0',
        sessionId: 'session-123',
        deviceId: 'device-abc',
        eventId: 'evt-001',
        module: EventModule.network,
        eventType: 'request',
        timestamp: DateTime.now(),
        payload: {},
      );
      final result = EventValidator.validate(e);
      expect(result, isA<ValidationFailure>());
    });
  });

  group('EventEnvelope seqNo/truncated/byteSize/copyWith', () {
    EventEnvelope makeEnvelope(Map<String, dynamic> payload) => EventEnvelope(
          protocolVersion: '1.0.0',
          sessionId: 's',
          deviceId: 'd',
          eventId: 'e',
          module: EventModule.logs,
          eventType: 'log',
          timestamp: DateTime.utc(2026),
          payload: payload,
        );

    test('seqNo defaults to null, truncated defaults to false', () {
      final e = makeEnvelope({'msg': 'hi'});
      expect(e.seqNo, isNull);
      expect(e.truncated, isFalse);
    });

    test('byteSize equals utf8 byte length of jsonEncode(toJson())', () {
      final e = makeEnvelope({'msg': 'hello'});
      final expected = utf8.encode(jsonEncode(e.toJson())).length;
      expect(e.byteSize, expected);
    });

    test('copyWith seqNo produces new envelope with updated seqNo', () {
      final e = makeEnvelope({}).copyWith(seqNo: 42);
      expect(e.seqNo, 42);
      expect(e.truncated, isFalse);
    });

    test('toJson includes seqNo when non-null and truncated when true', () {
      final e = makeEnvelope({}).copyWith(seqNo: 1, truncated: true);
      final j = e.toJson();
      expect(j['seqNo'], 1);
      expect(j['truncated'], true);
    });

    test('toJson omits seqNo when null and omits truncated when false', () {
      final j = makeEnvelope({}).toJson();
      expect(j.containsKey('seqNo'), isFalse);
      expect(j.containsKey('truncated'), isFalse);
    });

    test('fromJson round-trips seqNo and truncated', () {
      final original =
          makeEnvelope({'x': 1}).copyWith(seqNo: 7, truncated: true);
      final roundTripped = EventEnvelope.fromJson(original.toJson());
      expect(roundTripped.seqNo, 7);
      expect(roundTripped.truncated, isTrue);
    });

    test('payload is unmodifiable after construction', () {
      final e = makeEnvelope({'x': 1});
      expect(() => e.payload['y'] = 2, throwsUnsupportedError);
    });

    test('payload remains unmodifiable after copyWith', () {
      final e = makeEnvelope({'x': 1}).copyWith(payload: {'a': 1});
      expect(() => e.payload['b'] = 2, throwsUnsupportedError);
    });

    test('payload is unmodifiable after fromJson', () {
      final original = makeEnvelope({'x': 1});
      final roundTripped = EventEnvelope.fromJson(original.toJson());
      expect(() => roundTripped.payload['y'] = 2, throwsUnsupportedError);
    });

    test('nested map in payload is unmodifiable after construction', () {
      final e = makeEnvelope({
        'meta': {'env': 'prod'}
      });
      expect(
        () => (e.payload['meta'] as Map)['env'] = 'staging',
        throwsUnsupportedError,
      );
    });

    test('nested list in payload is unmodifiable after construction', () {
      final e = makeEnvelope({
        'tags': ['a', 'b']
      });
      expect(
        () => (e.payload['tags'] as List).add('c'),
        throwsUnsupportedError,
      );
    });

    test('deeply nested structure is unmodifiable after construction', () {
      final e = makeEnvelope({
        'outer': {
          'inner': {'key': 'value'}
        }
      });
      expect(
        () => ((e.payload['outer'] as Map)['inner'] as Map)['key'] = 'mutated',
        throwsUnsupportedError,
      );
    });

    test('nested map is unmodifiable after copyWith', () {
      final e = makeEnvelope({'x': 1}).copyWith(payload: {
        'meta': {'env': 'prod'}
      });
      expect(
        () => (e.payload['meta'] as Map)['env'] = 'staging',
        throwsUnsupportedError,
      );
    });

    test('nested map is unmodifiable after fromJson', () {
      final original = makeEnvelope({
        'meta': {'env': 'prod'}
      });
      final roundTripped = EventEnvelope.fromJson(original.toJson());
      expect(
        () => (roundTripped.payload['meta'] as Map)['env'] = 'staging',
        throwsUnsupportedError,
      );
    });

    test('caller-owned map does not alias stored payload', () {
      final callerMap = {'x': 1};
      final e = makeEnvelope(callerMap);
      callerMap['x'] = 999;
      expect(e.payload['x'], 1);
    });

    test('caller-owned nested map does not alias stored payload', () {
      final nested = {'env': 'prod'};
      final e = makeEnvelope({'meta': nested});
      nested['env'] = 'staging';
      expect((e.payload['meta'] as Map)['env'], 'prod');
    });
  });

  group('ProtocolVersion', () {
    test('parses valid version string', () {
      final v = ProtocolVersion.parse('1.2.3');
      expect(v.major, equals(1));
      expect(v.minor, equals(2));
      expect(v.patch, equals(3));
    });

    test('detects compatible versions', () {
      const v1 = ProtocolVersion(major: 1, minor: 0, patch: 0);
      const v2 = ProtocolVersion(major: 1, minor: 5, patch: 2);
      expect(v1.isCompatibleWith(v2), isTrue);
    });

    test('detects incompatible major versions', () {
      const v1 = ProtocolVersion(major: 1, minor: 0, patch: 0);
      const v2 = ProtocolVersion(major: 2, minor: 0, patch: 0);
      expect(v1.isCompatibleWith(v2), isFalse);
    });

    test('throws on invalid version string', () {
      expect(() => ProtocolVersion.parse('1.0'), throwsFormatException);
    });
  });
}
