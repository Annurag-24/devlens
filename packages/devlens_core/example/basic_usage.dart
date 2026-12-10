import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:uuid/uuid.dart';

void main() {
  final store = InMemoryEventStore();
  final pipeline = LocalEventPipeline(
    localSessionId: 'example-session',
    store: store,
  );

  final uuid = const Uuid();

  for (var i = 1; i <= 3; i++) {
    pipeline.submit(EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: 'will-be-overwritten',
      deviceId: 'device-001',
      eventId: uuid.v4(),
      module: EventModule.logs,
      eventType: 'log',
      timestamp: DateTime.now().toUtc(),
      payload: {'message': 'Event $i', 'index': i},
    ));
  }

  final events = store.snapshot;
  print('Stored ${events.length} events:');
  for (final e in events) {
    print('  seqNo=${e.seqNo} sessionId=${e.sessionId} '
        'payload=${e.payload}');
  }
}
