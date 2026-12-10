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

  test('init() with sqlitePersistence=true succeeds', () async {
    await DevLens.init(config: _sqliteConfig);
    expect(DevLens.isInitialized, isTrue);
  });

  test('eventStream emits submitted events', () async {
    await DevLens.init(config: _sqliteConfig);
    final received = <EventEnvelope>[];
    final sub = DevLens.eventStream.listen(received.add);
    DevLens.ingress!.submit(makeEnvelope('e1'));
    await Future<void>.delayed(Duration.zero);
    expect(received, hasLength(1));
    await sub.cancel();
  });

  test('recentEvents returns current memory snapshot', () async {
    await DevLens.init(config: _sqliteConfig);
    expect(DevLens.recentEvents, isEmpty);
    DevLens.ingress!.submit(makeEnvelope('e1'));
    expect(DevLens.recentEvents, hasLength(1));
  });

  test('dispose() cleanly cancels sqlite subscription and retention timer',
      () async {
    await DevLens.init(config: _sqliteConfig);
    await DevLens.dispose();
    expect(DevLens.isInitialized, isFalse);
  });

  test('dispose() immediately after init() — retention timer must NOT fire',
      () async {
    await DevLens.init(config: _sqliteConfig);
    await DevLens.dispose();
    await Future<void>.delayed(const Duration(seconds: 3));
    expect(DevLens.isInitialized, isFalse);
  });

  test('SQLite init failure falls back to memory-only mode', () async {
    DevLens.debugSqliteDbPath = '/nonexistent_root/no_permission/test.db';
    await DevLens.init(config: _sqliteConfig);
    expect(DevLens.isInitialized, isTrue);
    expect(
      () => DevLens.queryEvents(EventQuery(sessionId: 'x', limit: 1)),
      throwsA(isA<StateError>()),
    );
  });
}
