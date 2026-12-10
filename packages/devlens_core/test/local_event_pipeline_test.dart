import 'dart:async';

import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_core/src/in_memory_event_store.dart';
import 'package:devlens_core/src/local_event_pipeline.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

import 'helpers/test_envelopes.dart';

void main() {
  group('LocalEventPipeline', () {
    test('submit assigns monotonically increasing seqNo starting at 1', () {
      final store = InMemoryEventStore();
      final pipeline =
          LocalEventPipeline(localSessionId: 's', store: store);
      pipeline.submit(makeEnvelope({'n': 1}, eventId: 'e1'));
      pipeline.submit(makeEnvelope({'n': 2}, eventId: 'e2'));
      final seqNos = store.snapshot.map((e) => e.seqNo).toList();
      expect(seqNos, [1, 2]);
    });

    test(
        'test_concurrent_submit_sequence_monotonic: submit called twice synchronously produces gap-free seqNos',
        () {
      final store = InMemoryEventStore();
      final pipeline =
          LocalEventPipeline(localSessionId: 's', store: store);
      pipeline.submit(makeEnvelope({'n': 1}, eventId: 'e1'));
      pipeline.submit(makeEnvelope({'n': 2}, eventId: 'e2'));
      final seq = store.snapshot.map((e) => e.seqNo!).toList()..sort();
      expect(seq, [1, 2]);
    });

    test('submit overwrites sessionId with localSessionId', () {
      final store = InMemoryEventStore();
      final pipeline =
          LocalEventPipeline(localSessionId: 'my-session', store: store);
      pipeline.submit(makeEnvelope({'x': 1}, sessionId: 'wrong', eventId: 'e1'));
      expect(store.snapshot.first.sessionId, 'my-session');
    });

    test('submit forwards envelope to registered transport', () async {
      final store = InMemoryEventStore();
      final transport = _CapturingTransport();
      final pipeline =
          LocalEventPipeline(localSessionId: 's', store: store);
      pipeline.addTransport(transport);
      pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
      await Future<void>.delayed(Duration.zero);
      expect(transport.received.length, 1);
    });

    test('removed transport does not receive new events', () async {
      final store = InMemoryEventStore();
      final transport = _CapturingTransport();
      final pipeline =
          LocalEventPipeline(localSessionId: 's', store: store);
      pipeline.addTransport(transport);
      pipeline.removeTransport(transport);
      pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
      await Future<void>.delayed(Duration.zero);
      expect(transport.received, isEmpty);
    });

    test(
        'test_transport_exception_isolated: throwing transport does not prevent store write',
        () async {
      final store = InMemoryEventStore();
      final pipeline =
          LocalEventPipeline(localSessionId: 's', store: store);
      pipeline.addTransport(_ThrowingTransport());
      pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
      await Future<void>.delayed(Duration.zero);
      expect(store.snapshot.length, 1);
    });

    test('submit returns before async transport send completes', () {
      final store = InMemoryEventStore();
      final pipeline =
          LocalEventPipeline(localSessionId: 's', store: store);
      pipeline.addTransport(_SlowTransport());
      pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
      // synchronous check — no await
      expect(store.snapshot.length, 1);
    });

    test(
        'duplicate eventId at pipeline level: no seqNo gap, transport not called twice',
        () async {
      final store = InMemoryEventStore();
      final transport = _CapturingTransport();
      final pipeline =
          LocalEventPipeline(localSessionId: 's', store: store);
      pipeline.addTransport(transport);
      final e = makeEnvelope({'n': 1}, eventId: 'dup-id');
      pipeline.submit(e);
      pipeline.submit(e); // duplicate
      pipeline.submit(makeEnvelope({'n': 3}, eventId: 'e3'));
      await Future<void>.delayed(Duration.zero);
      final seqNos = store.snapshot.map((ev) => ev.seqNo).toList();
      expect(seqNos, [1, 2]); // no gap at seqNo 2
      expect(transport.received.map((ev) => ev.seqNo).toList(), [1, 2]);
    });

    test('async-throwing transport error does not escape to caller zone',
        () async {
      final store = InMemoryEventStore();
      final pipeline =
          LocalEventPipeline(localSessionId: 's', store: store);
      pipeline.addTransport(_AsyncThrowingTransport());
      final errors = <Object>[];
      await runZonedGuarded(
        () async {
          pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
          await Future<void>.delayed(const Duration(milliseconds: 50));
        },
        (err, _) => errors.add(err),
      );
      expect(store.snapshot.length, 1);
      expect(errors, isEmpty);
    });
  });
}

class _CapturingTransport implements EventTransport {
  final received = <EventEnvelope>[];
  @override
  void sendEvent(EventEnvelope e) => received.add(e);
  @override
  bool get isConnected => true;
}

class _ThrowingTransport implements EventTransport {
  @override
  void sendEvent(EventEnvelope e) => throw Exception('transport error');
  @override
  bool get isConnected => true;
}

class _SlowTransport implements EventTransport {
  @override
  Future<void> sendEvent(EventEnvelope e) async =>
      Future<void>.delayed(const Duration(milliseconds: 100));
  @override
  bool get isConnected => true;
}

class _AsyncThrowingTransport implements EventTransport {
  @override
  Future<void> sendEvent(EventEnvelope e) async {
    await Future<void>.delayed(Duration.zero);
    throw Exception('async transport error');
  }

  @override
  bool get isConnected => true;
}
