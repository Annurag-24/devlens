import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:devlens_desktop/core/storage/database/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppDatabase data correctness', () {
    late AppDatabase db;

    setUp(() async {
      db = await AppDatabase.openForTesting();
    });

    tearDown(() async {
      await db.db.close();
    });

    test('schema version is 5', () async {
      final version = await db.db.getVersion();
      expect(version, 5);
    });

    test('all required tables exist', () async {
      final result = await db.db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name",
      );
      final tables = result.map((r) => r['name'] as String).toSet();
      for (final expected in [
        'devices',
        'apps',
        'sessions',
        'network_records',
        'logs',
        'timeline_events',
        'frame_metrics',
        'memory_metrics',
        'startup_metrics',
        'db_connections',
        'db_queries',
        'custom_events',
      ]) {
        expect(tables, contains(expected),
            reason: 'Table $expected must exist');
      }
    });

    test('device row inserts and retrieves correctly', () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.db.insert('devices', {
        'device_id': 'dev-1',
        'display_name': 'Pixel 8',
        'platform': 'android',
        'device_model': 'Pixel 8',
        'os_version': '14',
        'first_seen': now,
        'last_seen': now,
      });

      final rows = await db.db
          .query('devices', where: 'device_id = ?', whereArgs: ['dev-1']);
      expect(rows.length, 1);
      expect(rows.first['display_name'], 'Pixel 8');
      expect(rows.first['platform'], 'android');
    });

    test('session links to device via foreign reference', () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.db.insert('devices', {
        'device_id': 'dev-2',
        'display_name': 'iPhone 15',
        'platform': 'ios',
        'device_model': 'iPhone 15',
        'os_version': '17',
        'first_seen': now,
        'last_seen': now,
      });
      await db.db.insert('apps', {
        'app_id': 'app-1',
        'app_name': 'TestApp',
        'app_version': '1.0.0',
        'platform': 'ios',
        'last_connected': now,
      });
      await db.db.insert('sessions', {
        'session_id': 'sess-1',
        'device_id': 'dev-2',
        'app_id': 'app-1',
        'started_at': now,
        'ended_at': null,
        'status': 'active',
        'sdk_version': '0.1.0',
        'protocol_version': '1.0',
      });

      final sessions = await db.db
          .query('sessions', where: 'device_id = ?', whereArgs: ['dev-2']);
      expect(sessions.length, 1);
      expect(sessions.first['session_id'], 'sess-1');
    });

    test('network_requests row inserts with all required fields', () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.db.insert('devices', {
        'device_id': 'dev-3',
        'display_name': 'Test',
        'platform': 'android',
        'device_model': 'Test',
        'os_version': '13',
        'first_seen': now,
        'last_seen': now,
      });
      await db.db.insert('apps', {
        'app_id': 'app-2',
        'app_name': 'App2',
        'app_version': '1.0.0',
        'platform': 'android',
        'last_connected': now,
      });
      await db.db.insert('sessions', {
        'session_id': 'sess-2',
        'device_id': 'dev-3',
        'app_id': 'app-2',
        'started_at': now,
        'ended_at': null,
        'status': 'active',
        'sdk_version': '0.1.0',
        'protocol_version': '1.0',
      });

      await db.db.insert('network_records', {
        'request_id': 'req-1',
        'session_id': 'sess-2',
        'device_id': 'dev-3',
        'method': 'GET',
        'url': 'https://api.example.com/users',
        'scheme': 'https',
        'host': 'api.example.com',
        'port': 443,
        'path': '/users',
        'query_parameters': '{}',
        'request_headers': '{}',
        'request_body': null,
        'request_body_truncated': 0,
        'request_body_size': null,
        'request_timestamp': now,
        'capture_adapter': 'dio',
        'sdk_version': '0.1.0',
        'platform': 'android',
        'app_version': '1.0.0',
        'status': 'completed',
        'status_code': 200,
        'response_headers': '{}',
        'response_body': null,
        'response_body_truncated': 0,
        'response_body_size': 1024,
        'response_timestamp': now + 150,
        'duration_ms': 150,
        'failure_type': null,
        'error_message': null,
      });

      final rows = await db.db.query('network_records',
          where: 'request_id = ?', whereArgs: ['req-1']);
      expect(rows.length, 1);
      expect(rows.first['method'], 'GET');
      expect(rows.first['status_code'], 200);
      expect(rows.first['duration_ms'], 150);
    });

    test('duplicate primary key insert fails cleanly', () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.db.insert('devices', {
        'device_id': 'dup-1',
        'display_name': 'Phone',
        'platform': 'android',
        'device_model': 'Phone',
        'os_version': '14',
        'first_seen': now,
        'last_seen': now,
      });

      expect(
        () async => db.db.insert('devices', {
          'device_id': 'dup-1',
          'display_name': 'Phone2',
          'platform': 'android',
          'device_model': 'Phone2',
          'os_version': '14',
          'first_seen': now,
          'last_seen': now,
        }),
        throwsA(anything),
      );
    });

    test('upsert updates existing device last_seen', () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.db.insert('devices', {
        'device_id': 'upsert-dev',
        'display_name': 'OldName',
        'platform': 'android',
        'device_model': 'Model',
        'os_version': '13',
        'first_seen': now,
        'last_seen': now,
      });

      final later = now + 60000;
      await db.db.insert(
        'devices',
        {
          'device_id': 'upsert-dev',
          'display_name': 'NewName',
          'platform': 'android',
          'device_model': 'Model',
          'os_version': '13',
          'first_seen': now,
          'last_seen': later,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      final rows = await db.db
          .query('devices', where: 'device_id = ?', whereArgs: ['upsert-dev']);
      expect(rows.first['last_seen'], later);
      expect(rows.first['display_name'], 'NewName');
    });
  });
}
