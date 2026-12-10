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
  }) : _controller = StreamController<EventEnvelope>.broadcast() {
    if (maxEvents <= 0) {
      throw ArgumentError.value(maxEvents, 'maxEvents', 'must be > 0');
    }
    if (maxBytes <= 0) {
      throw ArgumentError.value(maxBytes, 'maxBytes', 'must be > 0');
    }
    if (maxEventBytes <= 0) {
      throw ArgumentError.value(maxEventBytes, 'maxEventBytes', 'must be > 0');
    }
    if (maxEventBytes > maxBytes) {
      throw ArgumentError(
        'maxEventBytes ($maxEventBytes) must not exceed maxBytes ($maxBytes)',
      );
    }
  }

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
  bool write(EventEnvelope envelope) {
    if (_seenIds.contains(envelope.eventId)) return false;

    EventEnvelope toStore;
    try {
      toStore = envelope.byteSize > maxEventBytes
          ? _truncatePayload(envelope, maxEventBytes)
          : envelope;
    } catch (_) {
      toStore =
          envelope.copyWith(payload: {'_unencodable': true}, truncated: true);
    }

    _buffer.add(
      toStore,
      maxCount: maxEvents,
      maxBytes: maxBytes,
      onEvict: (evicted) => _seenIds.remove(evicted.eventId),
    );
    _seenIds.add(toStore.eventId);

    if (!_controller.isClosed) {
      _controller.add(toStore);
    }
    return true;
  }

  @override
  Future<List<EventEnvelope>> query(EventQuery q) {
    if (q.limit < 0) {
      throw ArgumentError.value(q.limit, 'limit', 'must be >= 0');
    }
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

  void add(
    EventEnvelope e, {
    required int maxCount,
    required int maxBytes,
    void Function(EventEnvelope)? onEvict,
  }) {
    while (_events.length >= maxCount ||
        (_events.isNotEmpty && _totalBytes + e.byteSize > maxBytes)) {
      final evicted = _events.removeFirst();
      _totalBytes -= evicted.byteSize;
      onEvict?.call(evicted);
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
    var count = _events.length;
    while (count-- > 0) {
      final e = _events.removeFirst();
      if (test(e)) {
        _totalBytes -= e.byteSize;
        onRemoved?.call(e);
      } else {
        _events.addLast(e);
      }
    }
  }
}

EventEnvelope _truncatePayload(EventEnvelope envelope, int maxEventBytes) {
  final original = envelope.payload;

  // Compute base size: envelope JSON with just {"_truncated": true} as payload.
  // This is the fixed overhead. Each additional entry costs:
  //   utf8.encode(jsonEncode({key: value})).length - 1
  // (the -1 removes the closing } of the single-entry map object, and the
  // leading comma separator for each entry after the first is implicitly
  // counted because _truncated is already in the base).
  final baseSize = utf8
      .encode(jsonEncode(envelope.copyWith(
        payload: {'_truncated': true},
        truncated: true,
      ).toJson()))
      .length;

  if (baseSize >= maxEventBytes) {
    return envelope.copyWith(payload: {'_truncated': true}, truncated: true);
  }

  var budget = maxEventBytes - baseSize;
  final result = <String, dynamic>{};

  for (final entry in original.entries) {
    if (entry.key == '_truncated') continue;
    // Cost of this entry as an additional JSON map member: ,"key":value
    // = utf8.encode(jsonEncode({key: value})).length - 1
    final entryCost =
        utf8.encode(jsonEncode({entry.key: entry.value})).length - 1;
    if (entryCost <= budget) {
      result[entry.key] = entry.value;
      budget -= entryCost;
    }
    // continue: skip oversized entries, try subsequent smaller ones (finding 5)
  }

  result['_truncated'] = true;
  return envelope.copyWith(payload: result, truncated: true);
}
