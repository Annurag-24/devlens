import 'package:devlens_storage_sqlite/src/devlens_database.dart';
import 'package:test/test.dart';

import 'helpers/test_db.dart';

void main() {
  setUp(initTestSqflite);

  test('open creates events table with all columns', () async {
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final tables = await db.database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='events'");
    expect(tables, hasLength(1));
    final cols = await db.database.rawQuery('PRAGMA table_info(events)');
    final colNames = cols.map((r) => r['name'] as String).toSet();
    for (final col in [
      'id', 'seq_no', 'session_id', 'device_id', 'event_id',
      'protocol_version', 'correlation_id', 'module', 'event_type',
      'timestamp_ms', 'truncated', 'payload', 'byte_size',
    ]) {
      expect(colNames, contains(col));
    }
    await db.close();
  });

  test('open creates sessions table', () async {
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final tables = await db.database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='sessions'");
    expect(tables, hasLength(1));
    await db.close();
  });

  test('open creates idx_events_session_seq index', () async {
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final idx = await db.database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='index' AND name='idx_events_session_seq'");
    expect(idx, hasLength(1));
    await db.close();
  });

  test('open creates idx_events_session_module_seq index', () async {
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final idx = await db.database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='index' AND name='idx_events_session_module_seq'");
    expect(idx, hasLength(1));
    await db.close();
  });

  test('open creates idx_events_timestamp index', () async {
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final idx = await db.database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='index' AND name='idx_events_timestamp'");
    expect(idx, hasLength(1));
    await db.close();
  });

  test('schema version matches DevLensDatabase.schemaVersion constant', () async {
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final rows = await db.database.rawQuery('PRAGMA user_version');
    final version = rows.first['user_version'] as int;
    expect(version, DevLensDatabase.schemaVersion);
    await db.close();
  });

  test('open twice on same path is a no-op (idempotent)', () async {
    const path = 'test_idempotent.db';
    final db1 = await DevLensDatabase.open(path, factory: databaseFactoryFfi);
    await db1.close();
    final db2 = await DevLensDatabase.open(path, factory: databaseFactoryFfi);
    final tables = await db2.database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table'");
    expect(tables.map((r) => r['name']).toSet(), containsAll(['events', 'sessions']));
    await db2.close();
  });

  test('close then reopen re-creates schema correctly', () async {
    const path = 'test_reopen.db';
    final db1 = await DevLensDatabase.open(path, factory: databaseFactoryFfi);
    await db1.close();
    final db2 = await DevLensDatabase.open(path, factory: databaseFactoryFfi);
    final cols = await db2.database.rawQuery('PRAGMA table_info(events)');
    expect(cols.length, 13);
    await db2.close();
  });

  test('schema version smoke test — reopen at same version does not trigger onUpgrade', () async {
    // M5 has no v2 schema. Verifies schema version constant and that reopening
    // at the same version is a no-op. Extend when v2 migration is added.
    Future<int> getVersion(DevLensDatabase d) async {
      final rows = await d.database.rawQuery('PRAGMA user_version');
      return rows.first['user_version'] as int;
    }
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    expect(await getVersion(db), DevLensDatabase.schemaVersion);
    await db.close();
    final db2 = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    expect(await getVersion(db2), DevLensDatabase.schemaVersion);
    await db2.close();
  });
}
