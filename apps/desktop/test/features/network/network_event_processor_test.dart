import 'package:devlens_desktop/core/network/network_event_processor.dart';
import 'package:devlens_desktop/features/network/data/in_memory_network_repository.dart';
import 'package:devlens_desktop/features/network/domain/network_record.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

EventEnvelope _requestEnvelope({String requestId = 'req-1'}) {
  final event = NetworkRequestEvent(
    requestId: requestId,
    method: 'GET',
    url: 'https://api.example.com/users',
    scheme: 'https',
    host: 'api.example.com',
    port: 443,
    path: '/users',
    queryParameters: const {},
    requestHeaders: const {},
    requestBodyTruncated: false,
    requestTimestamp: DateTime(2024, 1, 1),
    captureAdapter: 'http',
    sdkVersion: '0.1.0',
    platform: 'flutter',
    appVersion: '1.0.0',
  );
  return EventEnvelope(
    protocolVersion: '1',
    sessionId: 'session-1',
    deviceId: 'device-1',
    eventId: 'event-1',
    module: EventModule.network,
    eventType: NetworkEventType.requestStarted,
    timestamp: event.requestTimestamp,
    payload: event.toJson(),
  );
}

EventEnvelope _responseEnvelope({
  String requestId = 'req-1',
  int statusCode = 200,
}) {
  final event = NetworkResponseEvent(
    requestId: requestId,
    statusCode: statusCode,
    responseHeaders: const {},
    responseBodyTruncated: false,
    responseTimestamp: DateTime(2024, 1, 1, 0, 0, 1),
    durationMs: 120,
  );
  return EventEnvelope(
    protocolVersion: '1',
    sessionId: 'session-1',
    deviceId: 'device-1',
    eventId: 'event-2',
    correlationId: requestId,
    module: EventModule.network,
    eventType: NetworkEventType.responseReceived,
    timestamp: event.responseTimestamp,
    payload: event.toJson(),
  );
}

void main() {
  group('NetworkEventProcessor', () {
    late InMemoryNetworkRepository repo;
    late NetworkEventProcessor processor;

    setUp(() {
      repo = InMemoryNetworkRepository();
      processor = NetworkEventProcessor(repository: repo);
    });
    tearDown(() => repo.dispose());

    test('processes request event — creates pending record', () async {
      await processor.process(_requestEnvelope());
      final record = await repo.getById('req-1');
      expect(record, isNotNull);
      expect(record!.status, NetworkRecordStatus.pending);
      expect(record.method, 'GET');
    });

    test('processes response event — updates record to success', () async {
      await processor.process(_requestEnvelope());
      await processor.process(_responseEnvelope());
      final record = await repo.getById('req-1');
      expect(record!.status, NetworkRecordStatus.success);
      expect(record.statusCode, 200);
      expect(record.durationMs, 120);
    });

    test('processes 4xx response — status is failure', () async {
      await processor.process(_requestEnvelope());
      await processor.process(_responseEnvelope(statusCode: 404));
      final record = await repo.getById('req-1');
      expect(record!.status, NetworkRecordStatus.failure);
      expect(record.statusCode, 404);
    });

    test('orphan response event is silently ignored', () async {
      // No request was processed for this response
      await processor.process(_responseEnvelope(requestId: 'unknown'));
      expect(await repo.getById('unknown'), isNull);
    });
  });
}
