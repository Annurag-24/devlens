import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:devlens_desktop/core/storage/session_retention_service.dart';
import 'package:devlens_desktop/core/storage/database/app_database.dart';
import 'package:logging/logging.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('SessionRetentionService', () {
    late AppDatabase db;
    late SessionRetentionService svc;

    setUp(() async {
      // Use in-memory database to avoid cross-test state
      final raw = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: (db, version) async {
            await db.execute('''CREATE TABLE devices (
              device_id TEXT PRIMARY KEY, display_name TEXT NOT NULL,
              platform TEXT NOT NULL, device_model TEXT NOT NULL,
              os_version TEXT NOT NULL, first_seen INTEGER NOT NULL,
              last_seen INTEGER NOT NULL)''');
            await db.execute('''CREATE TABLE apps (
              app_id TEXT PRIMARY KEY, app_name TEXT NOT NULL,
              app_version TEXT NOT NULL, platform TEXT NOT NULL,
              last_connected INTEGER NOT NULL)''');
            await db.execute('''CREATE TABLE sessions (
              session_id TEXT PRIMARY KEY, device_id TEXT NOT NULL,
              app_id TEXT NOT NULL, started_at INTEGER NOT NULL,
              ended_at INTEGER, status TEXT NOT NULL,
              sdk_version TEXT NOT NULL, protocol_version TEXT NOT NULL,
              client_id TEXT)''');
            await db.execute(
                'CREATE TABLE network_records (request_id TEXT PRIMARY KEY, session_id TEXT NOT NULL)');
            await db.execute(
                'CREATE TABLE logs (log_id TEXT PRIMARY KEY, session_id TEXT NOT NULL)');
            await db.execute(
                'CREATE TABLE frame_metrics (id INTEGER PRIMARY KEY AUTOINCREMENT, session_id TEXT NOT NULL)');
            await db.execute(
                'CREATE TABLE memory_metrics (id INTEGER PRIMARY KEY AUTOINCREMENT, session_id TEXT NOT NULL)');
            await db.execute(
                'CREATE TABLE startup_metrics (id INTEGER PRIMARY KEY AUTOINCREMENT, session_id TEXT NOT NULL)');
            await db.execute(
                'CREATE TABLE timeline_events (id TEXT PRIMARY KEY, session_id TEXT NOT NULL)');
            await db.execute(
                'CREATE TABLE db_connections (connection_id TEXT PRIMARY KEY, session_id TEXT NOT NULL)');
            await db.execute(
                'CREATE TABLE db_queries (query_id TEXT PRIMARY KEY, session_id TEXT NOT NULL)');
            await db.execute(
                'CREATE TABLE db_schemas (id INTEGER PRIMARY KEY AUTOINCREMENT, session_id TEXT NOT NULL)');
          },
        ),
      );
      // Wrap in AppDatabase-like proxy by opening through the singleton reset
      db = _TestAppDatabase(raw);
      svc = SessionRetentionService(database: db, log: Logger('test'));
    });

    tearDown(() async {
      await db.close();
    });

    test('getStats returns zeroes on empty database', () async {
      final stats = await svc.getStats();
      expect(stats.totalSessions, 0);
      expect(stats.oldestSessionAt, isNull);
      expect(stats.networkRecordCount, 0);
      expect(stats.logCount, 0);
      expect(stats.dbQueryCount, 0);
    });

    test('pruneOldSessions does nothing when under limit', () async {
      final pruned = await svc.pruneOldSessions(maxSessions: 50);
      expect(pruned, 0);
    });

    test('deleteSession cascades all child records', () async {
      await db.db.insert('devices', {
        'device_id': 'dev-1',
        'display_name': 'Test Device',
        'platform': 'android',
        'device_model': 'Pixel 7',
        'os_version': '14',
        'first_seen': 0,
        'last_seen': 0,
      });
      await db.db.insert('apps', {
        'app_id': 'app-1',
        'app_name': 'Test App',
        'app_version': '1.0.0',
        'platform': 'android',
        'last_connected': 0,
      });
      await db.db.insert('sessions', {
        'session_id': 'ses-1',
        'device_id': 'dev-1',
        'app_id': 'app-1',
        'started_at': 1000,
        'status': 'terminated',
        'sdk_version': '0.1.0',
        'protocol_version': '1.0.0',
        'client_id': 'cli-1',
      });
      await db.db.insert('logs', {'log_id': 'log-1', 'session_id': 'ses-1'});

      final before = await svc.getStats();
      expect(before.totalSessions, 1);
      expect(before.logCount, 1);

      await svc.deleteSession('ses-1');

      final after = await svc.getStats();
      expect(after.totalSessions, 0);
      expect(after.logCount, 0);
    });
  });
}

class _TestAppDatabase implements AppDatabase {
  _TestAppDatabase(this._rawDb);
  final Database _rawDb;

  @override
  Database get db => _rawDb;

  @override
  Future<void> close() async {
    await _rawDb.close();
  }
}
