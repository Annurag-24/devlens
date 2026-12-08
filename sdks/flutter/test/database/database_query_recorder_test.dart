import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:devlens_flutter/src/database/database_capture_config.dart';
import 'package:devlens_flutter/src/database/database_event_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DatabaseEventBuilder', () {
    late DatabaseEventBuilder builder;

    setUp(() {
      builder = DatabaseEventBuilder(
        config: const DatabaseCaptureConfig(captureResultMetadata: true),
        sessionId: 'sess-1',
        sdkVersion: '0.1.0',
      );
    });

    test('success query event has correct fields', () {
      final now = DateTime.utc(2024, 1, 1, 12);
      final event = builder.buildQueryEvent(
        databaseId: 'db-1',
        queryId: 'qry-1',
        rawSql: 'SELECT * FROM users WHERE id = 1',
        startedAt: now,
        completedAt: now.add(const Duration(milliseconds: 15)),
        durationMs: 15,
        status: DatabaseQueryStatus.success,
        returnedRows: 3,
        adapterName: 'sqflite',
      );

      expect(event.sessionId, 'sess-1');
      expect(event.databaseId, 'db-1');
      expect(event.queryId, 'qry-1');
      expect(event.operation, DatabaseQueryOperation.select);
      expect(event.status, DatabaseQueryStatus.success);
      expect(event.durationMs, 15);
      expect(event.returnedRows, 3);
      expect(event.slowQueryLevel, SlowQueryLevel.normal);
      expect(event.normalizedSql, isNotNull);
    });

    test('slow query detection — slow', () {
      final now = DateTime.utc(2024);
      final event = builder.buildQueryEvent(
        databaseId: 'db-1',
        queryId: 'qry-2',
        rawSql: 'SELECT * FROM large_table',
        startedAt: now,
        completedAt: now.add(const Duration(milliseconds: 150)),
        durationMs: 150,
        status: DatabaseQueryStatus.success,
        adapterName: 'sqflite',
      );
      expect(event.slowQueryLevel, SlowQueryLevel.slow);
    });

    test('slow query detection — very slow', () {
      final now = DateTime.utc(2024);
      final event = builder.buildQueryEvent(
        databaseId: 'db-1',
        queryId: 'qry-3',
        rawSql: 'SELECT * FROM large_table',
        startedAt: now,
        completedAt: now.add(const Duration(milliseconds: 1500)),
        durationMs: 1500,
        status: DatabaseQueryStatus.success,
        adapterName: 'sqflite',
      );
      expect(event.slowQueryLevel, SlowQueryLevel.verySlow);
    });

    test('error event has error fields', () {
      final now = DateTime.utc(2024);
      final event = builder.buildQueryEvent(
        databaseId: 'db-1',
        queryId: 'qry-4',
        rawSql: 'SELECT * FROM nonexistent',
        startedAt: now,
        completedAt: now.add(const Duration(milliseconds: 5)),
        durationMs: 5,
        status: DatabaseQueryStatus.error,
        errorType: 'DatabaseException',
        errorMessage: 'no such table: nonexistent',
        adapterName: 'sqflite',
      );
      expect(event.status, DatabaseQueryStatus.error);
      expect(event.errorType, 'DatabaseException');
      expect(event.errorMessage, contains('nonexistent'));
    });

    test('sequence increments per event', () {
      final now = DateTime.utc(2024);
      final e1 = builder.buildQueryEvent(
        databaseId: 'db-1',
        queryId: 'q1',
        rawSql: 'SELECT 1',
        startedAt: now,
        completedAt: now,
        durationMs: 1,
        status: DatabaseQueryStatus.success,
        adapterName: 'sqflite',
      );
      final e2 = builder.buildQueryEvent(
        databaseId: 'db-1',
        queryId: 'q2',
        rawSql: 'SELECT 2',
        startedAt: now,
        completedAt: now,
        durationMs: 1,
        status: DatabaseQueryStatus.success,
        adapterName: 'sqflite',
      );
      expect(e2.sequence, greaterThan(e1.sequence));
    });

    test('result metadata excluded when captureResultMetadata=false', () {
      final b = DatabaseEventBuilder(
        config: const DatabaseCaptureConfig(captureResultMetadata: false),
        sessionId: 'sess-1',
        sdkVersion: '0.1.0',
      );
      final now = DateTime.utc(2024);
      final event = b.buildQueryEvent(
        databaseId: 'db-1',
        queryId: 'q1',
        rawSql: 'SELECT * FROM t',
        startedAt: now,
        completedAt: now,
        durationMs: 1,
        status: DatabaseQueryStatus.success,
        returnedRows: 100,
        adapterName: 'sqflite',
      );
      expect(event.returnedRows, isNull);
    });

    test('error message truncated to maxErrorMessageLength', () {
      final b = DatabaseEventBuilder(
        config: const DatabaseCaptureConfig(maxErrorMessageLength: 10),
        sessionId: 's',
        sdkVersion: '0.1.0',
      );
      final now = DateTime.utc(2024);
      final event = b.buildQueryEvent(
        databaseId: 'd',
        queryId: 'q',
        rawSql: 'SELECT 1',
        startedAt: now,
        completedAt: now,
        durationMs: 1,
        status: DatabaseQueryStatus.error,
        errorMessage: 'This error message is longer than ten characters',
        adapterName: 'sqflite',
      );
      expect(event.errorMessage!.length, lessThanOrEqualTo(10));
    });
  });
}
