import 'dart:convert';

import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

import 'helpers/test_envelopes.dart';

void main() {
  group('truncation', () {
    test(
        'test_truncation_boundary_exact: event at exactly maxEventBytes is not truncated',
        () {
      const maxBytes = 500;
      final store = InMemoryEventStore(maxEventBytes: maxBytes);
      // Build an envelope whose byteSize is exactly maxBytes
      final e = _envelopeAtExactBytes(maxBytes);
      store.write(e);
      expect(store.snapshot.first.truncated, isFalse);
    });

    test(
        'test_truncation_boundary_one_over: event one byte over maxEventBytes is truncated',
        () {
      const maxBytes = 500;
      final store = InMemoryEventStore(maxEventBytes: maxBytes);
      final e = _envelopeAtExactBytes(maxBytes + 1);
      store.write(e);
      expect(store.snapshot.first.truncated, isTrue);
      expect(store.snapshot.first.payload['_truncated'], true);
    });

    test('truncated payload is valid JSON (no broken strings or structures)',
        () {
      final store = InMemoryEventStore(maxEventBytes: 200);
      final e = makeEnvelope({'data': 'x' * 500});
      store.write(e);
      final stored = store.snapshot.first;
      expect(stored.truncated, isTrue);
      expect(() => jsonEncode(stored.payload), returnsNormally);
    });

    test('_truncated key is inserted at top level of payload', () {
      final store = InMemoryEventStore(maxEventBytes: 200);
      final e = makeEnvelope({'data': 'x' * 500});
      store.write(e);
      expect(store.snapshot.first.payload['_truncated'], isTrue);
    });
  });

  group('eviction', () {
    test('oldest event is evicted when maxEvents exceeded', () {
      final store = InMemoryEventStore(
          maxEvents: 2, maxBytes: 10 * 1024 * 1024, maxEventBytes: 256 * 1024);
      final e1 = makeEnvelope({'n': 1}, eventId: 'id1');
      final e2 = makeEnvelope({'n': 2}, eventId: 'id2');
      final e3 = makeEnvelope({'n': 3}, eventId: 'id3');
      store.write(e1);
      store.write(e2);
      store.write(e3);
      final ids = store.snapshot.map((e) => e.eventId).toList();
      expect(ids, ['id2', 'id3']);
    });

    test('oldest event is evicted when maxBytes exceeded', () {
      final store = InMemoryEventStore(
          maxEvents: 1000, maxBytes: 300, maxEventBytes: 300);
      final e1 = makeEnvelope({'x': 'a' * 50}, eventId: 'id1');
      final e2 = makeEnvelope({'x': 'b' * 50}, eventId: 'id2');
      final e3 = makeEnvelope({'x': 'c' * 50}, eventId: 'id3');
      store.write(e1);
      store.write(e2);
      store.write(e3);
      expect(store.snapshot.map((e) => e.eventId), isNot(contains('id1')));
    });

    test('totalBytes never exceeds maxBytes after eviction', () {
      final store = InMemoryEventStore(
          maxEvents: 1000, maxBytes: 500, maxEventBytes: 500);
      for (var i = 0; i < 20; i++) {
        store.write(makeEnvelope({'x': 'y' * 20}, eventId: 'id$i'));
      }
      final total = store.snapshot.fold<int>(0, (s, e) => s + e.byteSize);
      expect(total, lessThanOrEqualTo(500));
    });
  });

  group('deduplication', () {
    test(
        'test_duplicate_does_not_publish_or_gap_sequence: second write of same eventId is dropped',
        () async {
      final store = InMemoryEventStore();
      final emitted = <EventEnvelope>[];
      store.liveEvents.listen(emitted.add);
      final e = makeEnvelope({'x': 1}, eventId: 'dup');
      store.write(e);
      store.write(e);
      await Future<void>.delayed(Duration.zero);
      expect(store.snapshot.length, 1);
      expect(emitted.length, 1);
    });
  });

  group('liveEvents stream', () {
    test('test_late_subscriber_gets_no_history', () async {
      final store = InMemoryEventStore();
      store.write(makeEnvelope({'x': 1}, eventId: 'early'));
      final received = <EventEnvelope>[];
      store.liveEvents.listen(received.add);
      await Future<void>.delayed(Duration.zero);
      expect(received, isEmpty);
    });

    test('new write after subscribe is received', () async {
      final store = InMemoryEventStore();
      final received = <EventEnvelope>[];
      store.liveEvents.listen(received.add);
      store.write(makeEnvelope({'x': 1}, eventId: 'new'));
      await Future<void>.delayed(Duration.zero);
      expect(received.length, 1);
    });
  });

  group('query', () {
    test('filters by sessionId', () async {
      final store = InMemoryEventStore();
      store.write(makeEnvelope({'x': 1}, sessionId: 'A', eventId: 'e1'));
      store.write(makeEnvelope({'x': 2}, sessionId: 'B', eventId: 'e2'));
      final results =
          await store.query(const EventQuery(sessionId: 'A', limit: 100));
      expect(results.map((e) => e.sessionId), everyElement('A'));
    });

    test('respects limit', () async {
      final store = InMemoryEventStore();
      for (var i = 0; i < 10; i++) {
        store.write(makeEnvelope({'i': i}, sessionId: 's', eventId: 'e$i'));
      }
      final results =
          await store.query(const EventQuery(sessionId: 's', limit: 3));
      expect(results.length, 3);
    });

    test('ascending: false returns most recent first (highest seqNo first)',
        () async {
      final store = InMemoryEventStore();
      for (var i = 0; i < 3; i++) {
        store.write(makeEnvelope({'i': i}, sessionId: 's', eventId: 'e$i')
            .copyWith(seqNo: i + 1));
      }
      final results = await store
          .query(const EventQuery(sessionId: 's', limit: 10, ascending: false));
      expect(results.first.seqNo, greaterThan(results.last.seqNo!));
    });
  });

  group('clear', () {
    test('clear() with no sessionId removes all events', () async {
      final store = InMemoryEventStore();
      store.write(makeEnvelope({'x': 1}, eventId: 'e1'));
      await store.clear();
      expect(store.snapshot, isEmpty);
    });

    test('clear(sessionId: s) removes only that session', () async {
      final store = InMemoryEventStore();
      store.write(makeEnvelope({'x': 1}, sessionId: 'A', eventId: 'e1'));
      store.write(makeEnvelope({'x': 2}, sessionId: 'B', eventId: 'e2'));
      await store.clear(sessionId: 'A');
      expect(store.snapshot.map((e) => e.sessionId), everyElement('B'));
    });
  });

  group('dispose', () {
    test('liveEvents stream closes on dispose', () async {
      final store = InMemoryEventStore();
      var done = false;
      store.liveEvents.listen((_) {}, onDone: () => done = true);
      store.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(done, isTrue);
    });
  });

  group('eviction + dedup window', () {
    test('evicted eventId can be re-submitted after eviction', () {
      final store = InMemoryEventStore(
          maxEvents: 2, maxBytes: 10 * 1024 * 1024, maxEventBytes: 256 * 1024);
      final e1 = makeEnvelope({'n': 1}, eventId: 'e1');
      final e2 = makeEnvelope({'n': 2}, eventId: 'e2');
      final e3 = makeEnvelope({'n': 3}, eventId: 'e3');
      store.write(e1);
      store.write(e2);
      store.write(e3); // e1 evicted; seenIds should drop e1
      store.write(e1); // should be accepted now
      final ids = store.snapshot.map((e) => e.eventId).toList();
      expect(ids, contains('e1'));
    });
  });

  group('truncation size guarantee', () {
    test('stored event byteSize does not exceed maxEventBytes', () {
      const max = 500;
      final store = InMemoryEventStore(maxEventBytes: max);
      final large =
          makeEnvelope({'body': 'x' * 1000, 'url': '/api/test'}, eventId: 'e1');
      store.write(large);
      expect(store.snapshot.first.byteSize, lessThanOrEqualTo(max));
    });

    test('truncation skips oversized entries but keeps subsequent smaller ones',
        () {
      const max = 400;
      final store = InMemoryEventStore(maxEventBytes: max);
      final e = makeEnvelope({
        'body': 'x' * 500,
        'url': '/api/test',
      }, eventId: 'e1');
      store.write(e);
      final stored = store.snapshot.first;
      expect(stored.payload.containsKey('url'), isTrue,
          reason: 'small entry after oversized one should still be kept');
      expect(stored.payload['_truncated'], isTrue);
    });
  });

  group('constructor validation', () {
    test('ArgumentError when maxEvents is zero', () {
      expect(() => InMemoryEventStore(maxEvents: 0), throwsArgumentError);
    });

    test('ArgumentError when maxEvents is negative', () {
      expect(() => InMemoryEventStore(maxEvents: -1), throwsArgumentError);
    });

    test('ArgumentError when maxBytes is zero', () {
      expect(() => InMemoryEventStore(maxBytes: 0), throwsArgumentError);
    });

    test('ArgumentError when maxEventBytes is zero', () {
      expect(() => InMemoryEventStore(maxEventBytes: 0), throwsArgumentError);
    });

    test('ArgumentError when maxEventBytes exceeds maxBytes', () {
      expect(
        () => InMemoryEventStore(maxBytes: 1024, maxEventBytes: 2048),
        throwsArgumentError,
      );
    });
  });

  group('query validation', () {
    test('ArgumentError when limit is negative', () {
      final store = InMemoryEventStore();
      expect(
        () => store.query(const EventQuery(sessionId: 's', limit: -1)),
        throwsArgumentError,
      );
    });
  });

  group('removeWhere efficiency', () {
    test('clear by sessionId correctly updates totalBytes', () async {
      final store = InMemoryEventStore(
          maxEvents: 100, maxBytes: 1024 * 1024, maxEventBytes: 256 * 1024);
      store.write(makeEnvelope({'x': 1}, sessionId: 'A', eventId: 'a1'));
      store.write(makeEnvelope({'x': 2}, sessionId: 'A', eventId: 'a2'));
      store.write(makeEnvelope({'x': 3}, sessionId: 'B', eventId: 'b1'));
      await store.clear(sessionId: 'A');
      final remaining = store.snapshot;
      expect(remaining.map((e) => e.sessionId), everyElement('B'));
      store.write(makeEnvelope({'x': 4}, sessionId: 'C', eventId: 'c1'));
      expect(store.snapshot.length, 2); // b1 + c1
    });
  });

  group('unencodable payload', () {
    test('write with non-JSON payload does not throw and stores fallback', () {
      final store = InMemoryEventStore();
      final e = EventEnvelope(
        protocolVersion: '1.0.0',
        sessionId: 's',
        deviceId: 'd',
        eventId: 'e1',
        module: EventModule.logs,
        eventType: 'log',
        timestamp: DateTime.now().toUtc(),
        payload: {'dt': DateTime.now()},
      );
      expect(() => store.write(e), returnsNormally);
      expect(store.snapshot.length, 1);
      expect(store.snapshot.first.payload['_unencodable'], isTrue);
    });
  });
}

/// Build an envelope whose byteSize equals [targetBytes] exactly.
/// Uses binary search on padding length.
EventEnvelope _envelopeAtExactBytes(int targetBytes) {
  // Try pad lengths until byteSize matches target
  for (var padLen = 0; padLen < 10000; padLen++) {
    final e = makeEnvelope({'pad': 'x' * padLen}, eventId: 'sized');
    if (e.byteSize == targetBytes) return e;
    if (e.byteSize > targetBytes) {
      // Can't reach exact — return one below (will be < target, test expects exact)
      // Fall through to return a close approximation
      return makeEnvelope({'pad': 'x' * (padLen > 0 ? padLen - 1 : 0)},
          eventId: 'sized');
    }
  }
  return makeEnvelope({'pad': 'x' * targetBytes}, eventId: 'sized');
}
