import 'package:devlens_desktop/core/log_inspector/log_record.dart';
import 'package:devlens_desktop/core/log_inspector/log_repository.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InMemoryLogRepository', () {
    late InMemoryLogRepository repo;

    setUp(() => repo = InMemoryLogRepository());
    tearDown(() => repo.dispose());

    DevLensLogRecord makeRecord(String id, DevLensLogLevel level) =>
        DevLensLogRecord(
          logId: id,
          sessionId: 'sess-1',
          deviceId: 'dev-1',
          level: level,
          message: 'Message $id',
          loggerName: 'TestLogger',
          timestamp: DateTime.now(),
          sequenceNumber: 1,
        );

    test('watchAll emits empty list initially', () async {
      final first = await repo.watchAll().first;
      expect(first, isEmpty);
    });

    test('watchAll emits inserted record', () async {
      await repo.insert(makeRecord('log-1', DevLensLogLevel.info));
      final logs = await repo.watchAll().first;
      expect(logs.length, 1);
      expect(logs.first.logId, 'log-1');
    });

    test('watchAll emits empty after clear', () async {
      await repo.insert(makeRecord('log-1', DevLensLogLevel.info));
      await repo.clear();
      final logs = await repo.watchAll().first;
      expect(logs, isEmpty);
    });

    test('accumulates multiple inserts', () async {
      for (var i = 1; i <= 3; i++) {
        await repo.insert(makeRecord('log-$i', DevLensLogLevel.debug));
      }
      final logs = await repo.watchAll().first;
      expect(logs.length, 3);
    });
  });
}
