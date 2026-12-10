import 'dart:io';

import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _sqliteConfig = DevLensConfig(
  appName: 'TestApp',
  appVersion: '1.0.0',
  sqlitePersistence: true,
);

EventEnvelope makeEnvelope(String id, {String? sessionId}) => EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: sessionId ?? 'session-test',
      deviceId: 'dev-test',
      eventId: id,
      module: EventModule.custom,
      eventType: 'test.event',
      timestamp: DateTime.now(),
      payload: {},
      seqNo: 1,
    );

void main() {
  late Directory tempDir;

  setUpAll(() => sqfliteFfiInit());

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('devlens_test_');
    DevLens.debugSqliteDbPath = '${tempDir.path}/devlens_test.db';
    DevLens.debugDatabaseFactory = databaseFactoryFfi;
  });

  tearDown(() async {
    DevLens.debugSqliteDbPath = null;
    DevLens.debugDatabaseFactory = null;
    await DevLens.dispose();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test('queryEvents returns event written through ingress', () async {
    await DevLens.init(config: _sqliteConfig);
    final sessionId = DevLens.localSessionId!;
    DevLens.ingress!.submit(makeEnvelope('e1', sessionId: sessionId));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final results =
        await DevLens.queryEvents(EventQuery(sessionId: sessionId, limit: 10));
    expect(results, hasLength(1));
    expect(results.first.eventId, 'e1');
  });

  test('queryEvents throws StateError when sqlitePersistence=false', () async {
    DevLens.debugSqliteDbPath = null;
    await DevLens.init(
        config: const DevLensConfig(appName: 'Test', appVersion: '1.0'));
    expect(
      () => DevLens.queryEvents(
          EventQuery(sessionId: DevLens.localSessionId!, limit: 10)),
      throwsA(isA<StateError>()),
    );
  });

  test('previous session events visible after dispose + re-init', () async {
    final dbPath = '${tempDir.path}/devlens_cross_session.db';
    DevLens.debugSqliteDbPath = dbPath;

    await DevLens.init(config: _sqliteConfig);
    final firstSessionId = DevLens.localSessionId!;
    DevLens.ingress!.submit(makeEnvelope('e1', sessionId: firstSessionId));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await DevLens.dispose();

    DevLens.debugSqliteDbPath = dbPath;
    await DevLens.init(config: _sqliteConfig);
    final results = await DevLens.queryEvents(
        EventQuery(sessionId: firstSessionId, limit: 10));
    expect(results, hasLength(1));
  });

  test('listSessions returns both sessions after re-init', () async {
    final dbPath = '${tempDir.path}/devlens_sessions.db';
    DevLens.debugSqliteDbPath = dbPath;

    await DevLens.init(config: _sqliteConfig);
    await DevLens.dispose();

    DevLens.debugSqliteDbPath = dbPath;
    await DevLens.init(config: _sqliteConfig);
    final sessions = await DevLens.listSessions();
    expect(sessions.length, greaterThanOrEqualTo(2));
  });

  test('sqliteDroppedWrites and sqliteFailedWrites are 0 under normal load',
      () async {
    await DevLens.init(config: _sqliteConfig);
    for (var i = 0; i < 10; i++) {
      DevLens.ingress!
          .submit(makeEnvelope('e$i', sessionId: DevLens.localSessionId!));
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(DevLens.sqliteDroppedWrites, 0);
    expect(DevLens.sqliteFailedWrites, 0);
  });
}
