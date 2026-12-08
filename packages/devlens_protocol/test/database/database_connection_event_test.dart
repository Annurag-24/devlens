import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('DatabaseConnectionEvent', () {
    test('round-trip serialization', () {
      final event = DatabaseConnectionEvent(
        eventId: 'evt-1',
        sessionId: 'sess-1',
        deviceId: 'dev-1',
        databaseId: 'db-1',
        databaseName: 'App DB',
        engine: 'sqlite',
        adapterName: 'sqflite',
        schemaVersion: 3,
        status: 'connected',
        timestamp: DateTime.utc(2024, 1, 1, 12),
        correlationId: 'corr-1',
        sdkVersion: '0.1.0',
        sequence: 1,
      );

      final json = event.toJson();
      final decoded = DatabaseConnectionEvent.fromJson(json);

      expect(decoded.eventId, event.eventId);
      expect(decoded.databaseName, event.databaseName);
      expect(decoded.engine, event.engine);
      expect(decoded.adapterName, event.adapterName);
      expect(decoded.schemaVersion, event.schemaVersion);
      expect(decoded.status, event.status);
      expect(decoded.timestamp, event.timestamp);
      expect(decoded.correlationId, event.correlationId);
      expect(decoded.sequence, event.sequence);
    });

    test('null optional fields omitted from JSON', () {
      final event = DatabaseConnectionEvent(
        eventId: 'evt-1',
        sessionId: 'sess-1',
        deviceId: 'dev-1',
        databaseId: 'db-1',
        databaseName: 'App DB',
        engine: 'sqlite',
        adapterName: 'sqflite',
        status: 'connected',
        timestamp: DateTime.utc(2024, 1, 1),
        sdkVersion: '0.1.0',
        sequence: 0,
      );

      final json = event.toJson();
      expect(json.containsKey('schemaVersion'), isFalse);
      expect(json.containsKey('correlationId'), isFalse);
    });

    test('fromJson handles missing optional fields', () {
      final json = {
        'eventId': 'evt-1',
        'sessionId': 'sess-1',
        'deviceId': 'dev-1',
        'databaseId': 'db-1',
        'databaseName': 'App DB',
        'engine': 'sqlite',
        'adapterName': 'sqflite',
        'status': 'connected',
        'timestamp': '2024-01-01T00:00:00.000Z',
      };

      final event = DatabaseConnectionEvent.fromJson(json);
      expect(event.schemaVersion, isNull);
      expect(event.correlationId, isNull);
      expect(event.sdkVersion, '');
      expect(event.sequence, 0);
    });

    test('validate catches empty required fields', () {
      final event = DatabaseConnectionEvent(
        eventId: '',
        sessionId: 'sess-1',
        deviceId: 'dev-1',
        databaseId: 'db-1',
        databaseName: '',
        engine: 'sqlite',
        adapterName: 'sqflite',
        status: 'connected',
        timestamp: DateTime.utc(2024),
        sdkVersion: '',
        sequence: 0,
      );

      final errors = event.validate();
      expect(errors, contains('eventId is required'));
      expect(errors, contains('databaseName is required'));
    });
  });
}
