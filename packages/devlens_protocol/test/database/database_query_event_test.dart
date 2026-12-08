import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('DatabaseQueryEvent', () {
    final base = DatabaseQueryEvent(
      eventId: 'evt-1',
      sessionId: 'sess-1',
      databaseId: 'db-1',
      queryId: 'qry-1',
      operation: DatabaseQueryOperation.select,
      normalizedSql: 'SELECT * FROM users WHERE id = ?',
      tableNames: const ['users'],
      startedAt: DateTime.utc(2024, 1, 1, 12, 0, 0),
      completedAt: DateTime.utc(2024, 1, 1, 12, 0, 0, 50),
      durationMs: 50,
      status: DatabaseQueryStatus.success,
      affectedRows: null,
      returnedRows: 10,
      correlationId: 'corr-1',
      adapterName: 'sqflite',
      sdkVersion: '0.1.0',
      sequence: 5,
      slowQueryLevel: SlowQueryLevel.normal,
    );

    test('round-trip serialization', () {
      final json = base.toJson();
      final decoded = DatabaseQueryEvent.fromJson(json);

      expect(decoded.eventId, base.eventId);
      expect(decoded.operation, DatabaseQueryOperation.select);
      expect(decoded.normalizedSql, base.normalizedSql);
      expect(decoded.tableNames, base.tableNames);
      expect(decoded.durationMs, base.durationMs);
      expect(decoded.status, DatabaseQueryStatus.success);
      expect(decoded.returnedRows, 10);
      expect(decoded.correlationId, 'corr-1');
      expect(decoded.slowQueryLevel, SlowQueryLevel.normal);
    });

    test('all operations serialize correctly', () {
      for (final op in DatabaseQueryOperation.values) {
        final event = DatabaseQueryEvent(
          eventId: 'e',
          sessionId: 's',
          databaseId: 'd',
          queryId: 'q',
          operation: op,
          startedAt: DateTime.utc(2024),
          completedAt: DateTime.utc(2024),
          durationMs: 1,
          status: DatabaseQueryStatus.success,
          adapterName: 'sqflite',
          sdkVersion: '0.1.0',
          sequence: 0,
        );
        final decoded = DatabaseQueryEvent.fromJson(event.toJson());
        expect(decoded.operation, op);
      }
    });

    test('all slow query levels serialize', () {
      for (final level in SlowQueryLevel.values) {
        final event = DatabaseQueryEvent(
          eventId: 'e',
          sessionId: 's',
          databaseId: 'd',
          queryId: 'q',
          operation: DatabaseQueryOperation.select,
          startedAt: DateTime.utc(2024),
          completedAt: DateTime.utc(2024),
          durationMs: 1,
          status: DatabaseQueryStatus.success,
          adapterName: 'sqflite',
          sdkVersion: '0.1.0',
          sequence: 0,
          slowQueryLevel: level,
        );
        final decoded = DatabaseQueryEvent.fromJson(event.toJson());
        expect(decoded.slowQueryLevel, level);
      }
    });

    test('null optional fields omitted from JSON', () {
      final json = base.toJson();
      expect(json.containsKey('affectedRows'), isFalse);
      expect(json.containsKey('errorType'), isFalse);
      expect(json.containsKey('errorMessage'), isFalse);
    });

    test('error event with null normalizedSql', () {
      final event = DatabaseQueryEvent(
        eventId: 'e',
        sessionId: 's',
        databaseId: 'd',
        queryId: 'q',
        operation: DatabaseQueryOperation.other,
        startedAt: DateTime.utc(2024),
        completedAt: DateTime.utc(2024),
        durationMs: 5,
        status: DatabaseQueryStatus.error,
        errorType: 'DatabaseException',
        errorMessage: 'no such table: foo',
        adapterName: 'sqflite',
        sdkVersion: '0.1.0',
        sequence: 0,
      );
      final decoded = DatabaseQueryEvent.fromJson(event.toJson());
      expect(decoded.normalizedSql, isNull);
      expect(decoded.status, DatabaseQueryStatus.error);
      expect(decoded.errorType, 'DatabaseException');
    });

    test('fromJson with unknown operation defaults to other', () {
      final json = base.toJson();
      json['operation'] = 'unknownOp';
      final decoded = DatabaseQueryEvent.fromJson(json);
      expect(decoded.operation, DatabaseQueryOperation.other);
    });
  });
}
