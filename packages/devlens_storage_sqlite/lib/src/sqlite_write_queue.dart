import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:sqflite_common/sqflite.dart';

class SqliteWriteQueue {
  SqliteWriteQueue(this._db, {this.maxPending = 500});

  final Database _db;
  final int maxPending;
  final Queue<EventEnvelope> _queue = Queue();
  int _droppedWrites = 0;
  int _failedWrites = 0;
  bool _flushing = false;
  Completer<void>? _drainCompleter;

  int get droppedWrites => _droppedWrites;
  int get failedWrites => _failedWrites;

  void enqueue(EventEnvelope e) {
    if (_queue.length >= maxPending) {
      _queue.removeFirst();
      _droppedWrites++;
    }
    _queue.addLast(e);
    if (!_flushing) {
      _flushing = true;
      // Defer flush via scheduleMicrotask so all synchronous enqueue() calls
      // in the same event-loop turn complete before any item is removed from
      // the queue. Without this, _flush() would run synchronously to its first
      // await, dequeueing item 0 before item 501 is added, breaking the
      // capacity check.
      scheduleMicrotask(_flush);
    }
  }

  Future<void> _flush() async {
    while (_queue.isNotEmpty) {
      final e = _queue.removeFirst();
      try {
        await _db.insert(
          'events',
          _toRow(e),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      } catch (_) {
        _failedWrites++;
      }
    }
    _flushing = false;
    final c = _drainCompleter;
    _drainCompleter = null;
    c?.complete();
  }

  Future<void> drain() async {
    if (!_flushing && _queue.isEmpty) return;
    _drainCompleter ??= Completer<void>();
    await _drainCompleter!.future;
  }

  static Map<String, dynamic> _toRow(EventEnvelope e) => {
        'seq_no': e.seqNo ?? 0,
        'session_id': e.sessionId,
        'device_id': e.deviceId,
        'event_id': e.eventId,
        'protocol_version': e.protocolVersion,
        'correlation_id': e.correlationId,
        'module': e.module.name,
        'event_type': e.eventType,
        'timestamp_ms': e.timestamp.millisecondsSinceEpoch,
        'truncated': e.truncated ? 1 : 0,
        'payload': jsonEncode(e.payload),
        'byte_size': e.byteSize,
      };
}
