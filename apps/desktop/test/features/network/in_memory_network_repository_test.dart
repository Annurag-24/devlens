import 'package:devlens_desktop/features/network/data/in_memory_network_repository.dart';
import 'package:devlens_desktop/features/network/domain/network_record.dart';
import 'package:flutter_test/flutter_test.dart';

NetworkRecord _record({String id = 'req-1', String method = 'GET'}) {
  return NetworkRecord(
    requestId: id,
    sessionId: 'session-1',
    deviceId: 'device-1',
    method: method,
    url: 'https://api.example.com/users',
    scheme: 'https',
    host: 'api.example.com',
    port: 443,
    path: '/users',
    queryParameters: const {},
    requestHeaders: const {},
    requestBodyTruncated: false,
    requestTimestamp: DateTime(2024, 1, 1, 12, 0, 0),
    captureAdapter: 'http',
    sdkVersion: '0.1.0',
    platform: 'flutter',
    appVersion: '1.0.0',
    status: NetworkRecordStatus.pending,
    responseBodyTruncated: false,
  );
}

void main() {
  group('InMemoryNetworkRepository', () {
    late InMemoryNetworkRepository repo;

    setUp(() => repo = InMemoryNetworkRepository());
    tearDown(() => repo.dispose());

    test('getById returns null for unknown id', () async {
      expect(await repo.getById('missing'), isNull);
    });

    test('upsert then getById returns record', () async {
      final r = _record();
      await repo.upsert(r);
      final found = await repo.getById(r.requestId);
      expect(found, isNotNull);
      expect(found!.requestId, r.requestId);
    });

    test('upsert updates existing record', () async {
      final r = _record();
      await repo.upsert(r);
      final updated = r.copyWith(
          statusCode: 200, status: NetworkRecordStatus.success);
      await repo.upsert(updated);
      final found = await repo.getById(r.requestId);
      expect(found!.statusCode, 200);
      expect(found.status, NetworkRecordStatus.success);
    });

    test('clear removes all records', () async {
      await repo.upsert(_record(id: 'r1'));
      await repo.upsert(_record(id: 'r2'));
      await repo.clear();
      expect(await repo.getById('r1'), isNull);
      expect(await repo.getById('r2'), isNull);
    });

    test('watchAll emits after upsert', () async {
      final r = _record();
      // Subscribe before upsert so we receive the stream event
      final future = repo.watchAll().first;
      await repo.upsert(r);

      final records = await future;
      expect(records, hasLength(1));
      expect(records.first.requestId, r.requestId);
    });
  });
}
