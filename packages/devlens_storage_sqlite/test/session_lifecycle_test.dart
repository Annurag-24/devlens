import 'package:devlens_storage_sqlite/src/sqlite_event_store.dart';
import 'package:test/test.dart';

import 'helpers/test_db.dart';

void main() {
  late SqliteEventStore store;

  setUp(() async {
    initTestSqflite();
    store = await SqliteEventStore.open(
        dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
  });

  tearDown(() => store.close());

  test('openSession inserts a row with ended_at=null', () async {
    await store.openSession('s1', 'dev1', 'App', '1.0');
    final rows = await store.db
        .rawQuery("SELECT * FROM sessions WHERE session_id='s1'");
    expect(rows, hasLength(1));
    expect(rows.first['ended_at'], isNull);
    expect(rows.first['app_name'], 'App');
  });

  test('closeSession sets ended_at on correct row', () async {
    final before = DateTime.now().millisecondsSinceEpoch;
    await store.openSession('s1', 'dev1', 'App', '1.0');
    await store.closeSession('s1');
    final rows = await store.db
        .rawQuery("SELECT ended_at FROM sessions WHERE session_id='s1'");
    expect(rows.first['ended_at'], greaterThanOrEqualTo(before));
  });

  test('closeDanglingSessions sets ended_at on all open sessions', () async {
    await store.openSession('s1', 'dev1', 'App', '1.0');
    await store.openSession('s2', 'dev1', 'App', '1.0');
    await store.closeSession('s1');
    await store.closeDanglingSessions();
    final rows = await store.db.rawQuery(
        "SELECT session_id FROM sessions WHERE ended_at IS NULL");
    expect(rows, isEmpty);
  });

  test('listSessions returns all sessions ordered by started_at DESC', () async {
    await store.openSession('s1', 'dev1', 'App', '1.0');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await store.openSession('s2', 'dev1', 'App', '1.1');
    final sessions = await store.listSessions();
    expect(sessions, hasLength(2));
    expect(sessions.first.sessionId, 's2');
    expect(sessions.last.sessionId, 's1');
  });

  test('listSessions returns correct isActive status', () async {
    await store.openSession('s1', 'dev1', 'App', '1.0');
    await store.openSession('s2', 'dev1', 'App', '1.0');
    await store.closeSession('s1');
    final sessions = await store.listSessions();
    final s1 = sessions.firstWhere((s) => s.sessionId == 's1');
    final s2 = sessions.firstWhere((s) => s.sessionId == 's2');
    expect(s1.isActive, isFalse);
    expect(s2.isActive, isTrue);
  });

  test('crash recovery: closeDanglingSessions fixes open sessions from prior run',
      () async {
    await store.openSession('s1', 'dev1', 'App', '1.0');
    // Simulate restart: open same DB in a new store instance.
    final store2 = await SqliteEventStore.open(
        dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
    await store2.closeDanglingSessions();
    final sessions = await store2.listSessions();
    expect(sessions.first.isActive, isFalse);
    await store2.close();
  });
}
