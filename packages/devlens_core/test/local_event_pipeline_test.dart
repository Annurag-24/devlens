import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

import 'helpers/test_envelopes.dart';

void main() {
  group('LocalEventPipeline', () {
    test('submit assigns monotonically increasing seqNo starting at 1', () {
      final store = InMemoryEventStore();
      final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
      pipeline.submit(makeEnvelope({'n': 1}, eventId: 'e1'));
      pipeline.submit(makeEnvelope({'n': 2}, eventId: 'e2'));
      final seqNos = store.snapshot.map((e) => e.seqNo).toList();
      expect(seqNos, [1, 2]);
    });

    test(
        'test_concurrent_submit_sequence_monotonic: submit called twice synchronously produces gap-free seqNos',
        () {
      final store = InMemoryEventStore();
      final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
      pipeline.submit(makeEnvelope({'n': 1}, eventId: 'e1'));
      pipeline.submit(makeEnvelope({'n': 2}, eventId: 'e2'));
      final seq = store.snapshot.map((e) => e.seqNo!).toList()..sort();
      expect(seq, [1, 2]);
    });

    test('submit overwrites sessionId with localSessionId', () {
      final store = InMemoryEventStore();
      final pipeline =
          LocalEventPipeline(localSessionId: 'my-session', store: store);
      pipeline
          .submit(makeEnvelope({'x': 1}, sessionId: 'wrong', eventId: 'e1'));
      expect(store.snapshot.first.sessionId, 'my-session');
    });

    test('submit forwards envelope to registered transport', () async {
      final store = InMemoryEventStore();
      final transport = _CapturingTransport();
      final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
      pipeline.addTransport(transport);
      pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
      await Future<void>.delayed(Duration.zero);
      expect(transport.received.length, 1);
    });

    test('removed transport does not receive new events', () async {
      final store = InMemoryEventStore();
      final transport = _CapturingTransport();
      final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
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
      final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
      pipeline.addTransport(_ThrowingTransport());
      pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
      await Future<void>.delayed(Duration.zero);
      expect(store.snapshot.length, 1);
    });

    test('submit returns before async transport send completes', () {
      final store = InMemoryEventStore();
      final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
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
      final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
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

    test('onTransportError callback is called instead of printing', () {
      final errors = <Object>[];
      final store = InMemoryEventStore();
      final pipeline = LocalEventPipeline(
        localSessionId: 's',
        store: store,
        onTransportError: (err, _) => errors.add(err),
      );
      pipeline.addTransport(_ThrowingTransport());
      pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
      expect(errors.length, 1);
      expect(store.snapshot.length, 1);
    });

    test('onTransportError called for async-throwing transport', () async {
      final errors = <Object>[];
      final store = InMemoryEventStore();
      final pipeline = LocalEventPipeline(
        localSessionId: 's',
        store: store,
        onTransportError: (err, _) => errors.add(err),
      );
      pipeline.addTransport(_AsyncThrowingTransport());
      pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(errors.length, 1);
    });

    test('reentrant submit: later transports see event 1 before event 2', () {
      final store = InMemoryEventStore();
      final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
      final receivedByT2 = <int>[];

      pipeline.addTransport(_CallbackTransport((e) {
        if (e.seqNo == 1) {
          pipeline.submit(makeEnvelope({'n': 2}, eventId: 'e2'));
        }
      }));
      pipeline.addTransport(_CallbackTransport((e) {
        receivedByT2.add(e.seqNo!);
      }));

      pipeline.submit(makeEnvelope({'n': 1}, eventId: 'e1'));
      expect(receivedByT2, [1, 2]);
    });

    test('async-throwing transport error does not escape to caller zone',
        () async {
      final errors = <Object>[];
      final store = InMemoryEventStore();
      final pipeline = LocalEventPipeline(
        localSessionId: 's',
        store: store,
        onTransportError: (err, _) => errors.add(err),
      );
      pipeline.addTransport(_AsyncThrowingTransport());
      pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(store.snapshot.length, 1);
      expect(errors.length, 1);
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

class _CallbackTransport implements EventTransport {
  _CallbackTransport(this._onEvent);
  final void Function(EventEnvelope) _onEvent;
  @override
  void sendEvent(EventEnvelope e) => _onEvent(e);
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
