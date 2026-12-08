import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class AppDatabase {
  AppDatabase._(this._db);

  static AppDatabase? _instance;
  final Database _db;

  Database get db => _db;

  /// Opens a fresh in-memory database for use in tests only.
  /// Does not use or modify the process-wide singleton.
  static Future<AppDatabase> openForTesting() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 5,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return AppDatabase._(db);
  }

  static Future<AppDatabase> open() async {
    if (_instance != null) return _instance!;

    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final dbDir = await getDatabasesPath();
    final path = p.join(dbDir, 'devlens.db');

    final db = await openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    _instance = AppDatabase._(db);
    return _instance!;
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE devices (
        device_id TEXT PRIMARY KEY,
        display_name TEXT NOT NULL,
        platform TEXT NOT NULL,
        device_model TEXT NOT NULL,
        os_version TEXT NOT NULL,
        first_seen INTEGER NOT NULL,
        last_seen INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE apps (
        app_id TEXT PRIMARY KEY,
        app_name TEXT NOT NULL,
        app_version TEXT NOT NULL,
        platform TEXT NOT NULL,
        last_connected INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sessions (
        session_id TEXT PRIMARY KEY,
        device_id TEXT NOT NULL,
        app_id TEXT NOT NULL,
        started_at INTEGER NOT NULL,
        ended_at INTEGER,
        status TEXT NOT NULL,
        sdk_version TEXT NOT NULL,
        protocol_version TEXT NOT NULL,
        client_id TEXT,
        FOREIGN KEY (device_id) REFERENCES devices(device_id),
        FOREIGN KEY (app_id) REFERENCES apps(app_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE network_records (
        request_id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        device_id TEXT NOT NULL,
        method TEXT NOT NULL,
        url TEXT NOT NULL,
        scheme TEXT NOT NULL,
        host TEXT NOT NULL,
        port INTEGER NOT NULL,
        path TEXT NOT NULL,
        query_parameters TEXT NOT NULL,
        request_headers TEXT NOT NULL,
        request_body TEXT,
        request_body_truncated INTEGER NOT NULL,
        request_body_size INTEGER,
        request_timestamp INTEGER NOT NULL,
        capture_adapter TEXT NOT NULL,
        sdk_version TEXT NOT NULL,
        platform TEXT NOT NULL,
        app_version TEXT NOT NULL,
        status TEXT NOT NULL,
        status_code INTEGER,
        response_headers TEXT,
        response_body TEXT,
        response_body_truncated INTEGER NOT NULL DEFAULT 0,
        response_body_size INTEGER,
        response_timestamp INTEGER,
        duration_ms INTEGER,
        failure_type TEXT,
        error_message TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE logs (
        log_id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        device_id TEXT NOT NULL,
        level TEXT NOT NULL,
        message TEXT NOT NULL,
        logger_name TEXT NOT NULL,
        timestamp INTEGER NOT NULL,
        sequence_number INTEGER NOT NULL,
        error_message TEXT,
        error_stack_trace TEXT,
        extra TEXT
      )
    ''');

    await db
        .execute('CREATE INDEX idx_sessions_device ON sessions (device_id)');
    await db.execute(
        'CREATE INDEX idx_sessions_started ON sessions (started_at DESC)');
    await db.execute(
        'CREATE INDEX idx_network_session ON network_records (session_id)');
    await db.execute(
        'CREATE INDEX idx_network_timestamp ON network_records (request_timestamp DESC)');
    await db.execute('CREATE INDEX idx_logs_session ON logs (session_id)');
    await db
        .execute('CREATE INDEX idx_logs_timestamp ON logs (timestamp DESC)');
    await db.execute('CREATE INDEX idx_logs_level ON logs (level)');
    await _createPerformanceTables(db);
    await _createTimelineTables(db);
    await _createDatabaseTables(db);
    await _createCustomEventsTables(db);
  }

  static Future<void> _onUpgrade(
      Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createPerformanceTables(db);
    }
    if (oldVersion < 3) {
      await _createTimelineTables(db);
    }
    if (oldVersion < 4) {
      await _createDatabaseTables(db);
    }
    if (oldVersion < 5) {
      await _createCustomEventsTables(db);
    }
  }

  static Future<void> _createPerformanceTables(Database db) async {
    await db.execute('''
      CREATE TABLE frame_metrics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        device_id TEXT NOT NULL,
        batch_timestamp INTEGER NOT NULL,
        target_frame_us INTEGER NOT NULL,
        frames_json TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE memory_metrics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        device_id TEXT NOT NULL,
        rss_bytes INTEGER NOT NULL,
        timestamp INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE startup_metrics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        device_id TEXT NOT NULL,
        label TEXT NOT NULL,
        duration_ms INTEGER NOT NULL,
        timestamp INTEGER NOT NULL
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_frame_session ON frame_metrics (session_id)');
    await db.execute(
        'CREATE INDEX idx_frame_timestamp ON frame_metrics (batch_timestamp DESC)');
    await db.execute(
        'CREATE INDEX idx_memory_session ON memory_metrics (session_id)');
    await db.execute(
        'CREATE INDEX idx_memory_timestamp ON memory_metrics (timestamp DESC)');
  }

  static Future<void> _createTimelineTables(Database db) async {
    await db.execute('''
      CREATE TABLE timeline_events (
        id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        event_type TEXT NOT NULL,
        source_module TEXT NOT NULL,
        source_event_id TEXT NOT NULL,
        correlation_id TEXT,
        timestamp INTEGER NOT NULL,
        title TEXT NOT NULL,
        summary TEXT NOT NULL,
        severity TEXT NOT NULL DEFAULT 'info',
        metadata_json TEXT NOT NULL DEFAULT '{}'
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_timeline_session_time ON timeline_events (session_id, timestamp)');
    await db.execute(
        'CREATE INDEX idx_timeline_session_type ON timeline_events (session_id, event_type)');
    await db.execute(
        'CREATE INDEX idx_timeline_correlation ON timeline_events (correlation_id) WHERE correlation_id IS NOT NULL');
  }

  static Future<void> _createDatabaseTables(Database db) async {
    await db.execute('''
      CREATE TABLE db_connections (
        connection_id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        device_id TEXT NOT NULL,
        database_id TEXT NOT NULL,
        database_name TEXT NOT NULL,
        engine TEXT NOT NULL,
        adapter_name TEXT NOT NULL,
        schema_version INTEGER,
        status TEXT NOT NULL,
        connected_at INTEGER NOT NULL,
        disconnected_at INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE db_queries (
        query_id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        device_id TEXT NOT NULL,
        database_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        normalized_sql TEXT,
        table_names TEXT NOT NULL DEFAULT '[]',
        started_at INTEGER NOT NULL,
        completed_at INTEGER NOT NULL,
        duration_ms INTEGER NOT NULL,
        status TEXT NOT NULL,
        returned_rows INTEGER,
        affected_rows INTEGER,
        error_type TEXT,
        error_message TEXT,
        in_transaction INTEGER NOT NULL DEFAULT 0,
        correlation_id TEXT,
        adapter_name TEXT NOT NULL,
        sdk_version TEXT NOT NULL,
        sequence INTEGER NOT NULL,
        slow_query_level TEXT NOT NULL DEFAULT 'normal'
      )
    ''');

    await db.execute('''
      CREATE TABLE db_schemas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        database_id TEXT NOT NULL,
        captured_at INTEGER NOT NULL,
        schema_version INTEGER,
        tables_json TEXT NOT NULL,
        sdk_version TEXT NOT NULL
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_db_conn_session ON db_connections (session_id)');
    await db.execute(
        'CREATE INDEX idx_db_queries_session ON db_queries (session_id)');
    await db.execute(
        'CREATE INDEX idx_db_queries_started ON db_queries (started_at DESC)');
    await db.execute(
        'CREATE INDEX idx_db_queries_slow ON db_queries (slow_query_level, duration_ms DESC)');
    await db.execute(
        'CREATE INDEX idx_db_queries_dbid ON db_queries (database_id, started_at DESC)');
    await db.execute(
        'CREATE INDEX idx_db_schemas_dbid ON db_schemas (database_id, captured_at DESC)');
  }

  static Future<void> _createCustomEventsTables(Database db) async {
    await db.execute('''
      CREATE TABLE custom_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        event_id TEXT NOT NULL UNIQUE,
        event_name TEXT NOT NULL,
        event_type TEXT NOT NULL CHECK(event_type IN ('track', 'breadcrumb')),
        category TEXT,
        description TEXT,
        attributes_json TEXT NOT NULL DEFAULT '{}',
        correlation_id TEXT,
        sdk_version TEXT,
        timestamp INTEGER NOT NULL,
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now') * 1000)
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_custom_events_session ON custom_events (session_id)');
    await db.execute(
        'CREATE INDEX idx_custom_events_timestamp ON custom_events (timestamp DESC)');
    await db.execute(
        'CREATE INDEX idx_custom_events_name ON custom_events (event_name)');
  }

  Future<void> close() async {
    await _db.close();
    _instance = null;
  }
}
