import 'package:sqflite_common/sqflite.dart';

class DevLensDatabase {
  DevLensDatabase._(this._db);

  static const int schemaVersion = 1;

  static const String _createEvents = '''
    CREATE TABLE IF NOT EXISTS events (
      id               INTEGER PRIMARY KEY AUTOINCREMENT,
      seq_no           INTEGER NOT NULL,
      session_id       TEXT    NOT NULL,
      device_id        TEXT    NOT NULL,
      event_id         TEXT    NOT NULL,
      protocol_version TEXT    NOT NULL,
      correlation_id   TEXT,
      module           TEXT    NOT NULL,
      event_type       TEXT    NOT NULL,
      timestamp_ms     INTEGER NOT NULL,
      truncated        INTEGER NOT NULL DEFAULT 0,
      payload          TEXT    NOT NULL,
      byte_size        INTEGER NOT NULL,
      UNIQUE(event_id)
    )
  ''';

  static const String _createSessions = '''
    CREATE TABLE IF NOT EXISTS sessions (
      session_id  TEXT    PRIMARY KEY,
      device_id   TEXT    NOT NULL,
      app_name    TEXT,
      app_version TEXT,
      started_at  INTEGER NOT NULL,
      ended_at    INTEGER
    )
  ''';

  static const String _idxSessionSeq =
      'CREATE INDEX IF NOT EXISTS idx_events_session_seq ON events(session_id, seq_no DESC)';
  static const String _idxSessionModuleSeq =
      'CREATE INDEX IF NOT EXISTS idx_events_session_module_seq ON events(session_id, module, seq_no DESC)';
  static const String _idxTimestamp =
      'CREATE INDEX IF NOT EXISTS idx_events_timestamp ON events(timestamp_ms)';

  final Database _db;

  Database get database => _db;

  static Future<DevLensDatabase> open(String dbPath, {DatabaseFactory? factory}) async {
    final f = factory ?? databaseFactory;
    final db = await f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onCreate: _create,
        onUpgrade: _migrate,
      ),
    );
    return DevLensDatabase._(db);
  }

  static Future<void> _create(Database db, int version) async {
    await db.execute(_createEvents);
    await db.execute(_createSessions);
    await db.execute(_idxSessionSeq);
    await db.execute(_idxSessionModuleSeq);
    await db.execute(_idxTimestamp);
  }

  // Stub for future schema migrations.
  static Future<void> _migrate(Database db, int oldVersion, int newVersion) async {}

  Future<void> close() => _db.close();
}
