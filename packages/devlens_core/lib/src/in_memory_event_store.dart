import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:devlens_protocol/devlens_protocol.dart';

import 'event_store.dart';

class InMemoryEventStore implements EventStore {
  InMemoryEventStore({
    this.maxEvents = 1000,
    this.maxBytes = 8 * 1024 * 1024,
    this.maxEventBytes = 256 * 1024,
  }) : _controller = StreamController<EventEnvelope>.broadcast();

  final int maxEvents;
  final int maxBytes;
  final int maxEventBytes;

  final StreamController<EventEnvelope> _controller;
  final _RingBuffer _buffer = _RingBuffer();
  final Set<String> _seenIds = {};

  @override
  Stream<EventEnvelope> get liveEvents => _controller.stream;

  @override
  List<EventEnvelope> get snapshot =>
      List.unmodifiable(_buffer._events.toList());

  @override
  void write(EventEnvelope envelope) {
    if (_seenIds.contains(envelope.eventId)) return;

    final toStore = envelope.byteSize > maxEventBytes
        ? _truncatePayload(envelope, maxEventBytes)
        : envelope;

    _buffer.add(toStore, maxCount: maxEvents, maxBytes: maxBytes);
    _seenIds.add(toStore.eventId);

    if (!_controller.isClosed) {
      _controller.add(toStore);
    }
  }

  @override
  Future<List<EventEnvelope>> query(EventQuery q) {
    var results = _buffer._events.where((e) => e.sessionId == q.sessionId);

    if (q.module != null) {
      results = results.where((e) => e.module == q.module);
    }
    if (q.eventType != null) {
      results = results.where((e) => e.eventType == q.eventType);
    }
    if (q.afterSeqNo != null) {
      results = results.where((e) => (e.seqNo ?? 0) > q.afterSeqNo!);
    }

    var list = results.toList();
    if (q.ascending) {
      list.sort((a, b) => (a.seqNo ?? 0).compareTo(b.seqNo ?? 0));
    } else {
      list.sort((a, b) => (b.seqNo ?? 0).compareTo(a.seqNo ?? 0));
    }

    if (list.length > q.limit) {
      list = list.sublist(0, q.limit);
    }

    return Future.value(list);
  }

  @override
  Future<void> clear({String? sessionId}) {
    if (sessionId == null) {
      _buffer.clear();
      _seenIds.clear();
    } else {
      _buffer.removeWhere(
        (e) => e.sessionId == sessionId,
        onRemoved: (e) => _seenIds.remove(e.eventId),
      );
    }
    return Future.value();
  }

  void dispose() {
    _controller.close();
  }
}

class _RingBuffer {
  final Queue<EventEnvelope> _events = Queue();
  int _totalBytes = 0;

  void add(EventEnvelope e, {required int maxCount, required int maxBytes}) {
    while (_events.length >= maxCount ||
        (_events.isNotEmpty && _totalBytes + e.byteSize > maxBytes)) {
      final evicted = _events.removeFirst();
      _totalBytes -= evicted.byteSize;
    }
    _events.addLast(e);
    _totalBytes += e.byteSize;
  }

  void clear() {
    _events.clear();
    _totalBytes = 0;
  }

  void removeWhere(
    bool Function(EventEnvelope) test, {
    void Function(EventEnvelope)? onRemoved,
  }) {
    final toRemove = _events.where(test).toList();
    for (final e in toRemove) {
      _events.remove(e);
      _totalBytes -= e.byteSize;
      onRemoved?.call(e);
    }
  }
}

EventEnvelope _truncatePayload(EventEnvelope envelope, int maxEventBytes) {
  final original = envelope.payload;

  // Build a truncated payload by adding entries until adding the next would
  // exceed the limit. JSON-aware: we work at the map entry level.
  final truncated = <String, dynamic>{};

  for (final entry in original.entries) {
    final candidate = Map<String, dynamic>.from(truncated)..[entry.key] = entry.value;
    final candidateBytes =
        utf8.encode(jsonEncode(_envelopeJson(envelope, candidate))).length;
    if (candidateBytes <= maxEventBytes) {
      truncated[entry.key] = entry.value;
    } else {
      break;
    }
  }

  truncated['_truncated'] = true;
  return envelope.copyWith(payload: truncated, truncated: true);
}

/// Returns the full envelope JSON map with a substituted payload (for size calculation).
Map<String, dynamic> _envelopeJson(
    EventEnvelope base, Map<String, dynamic> payload) {
  return {
    'protocolVersion': base.protocolVersion,
    'sessionId': base.sessionId,
    'deviceId': base.deviceId,
    'eventId': base.eventId,
    if (base.correlationId != null) 'correlationId': base.correlationId,
    'module': base.module.name,
    'eventType': base.eventType,
    'timestamp': base.timestamp.toUtc().toIso8601String(),
    'payload': payload,
    if (base.seqNo != null) 'seqNo': base.seqNo,
    'truncated': true,
  };
}
