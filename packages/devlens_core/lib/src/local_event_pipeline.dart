import 'dart:async';

import 'package:devlens_protocol/devlens_protocol.dart';

import 'event_ingress.dart';
import 'event_store.dart';
import 'event_transport.dart';

class LocalEventPipeline implements EventIngress {
  LocalEventPipeline({
    required this.localSessionId,
    required EventStore store,
    void Function(Object error, StackTrace stack)? onTransportError,
  })  : _store = store,
        _onTransportError = onTransportError;

  final String localSessionId;
  final EventStore _store;
  final void Function(Object, StackTrace)? _onTransportError;
  final List<EventTransport> _transports = [];
  final List<EventEnvelope> _pendingSubmits = [];
  int _seqCounter = 0;
  bool _submitting = false;

  void addTransport(EventTransport transport) => _transports.add(transport);
  void removeTransport(EventTransport transport) =>
      _transports.remove(transport);

  @override
  void submit(EventEnvelope envelope) {
    if (_submitting) {
      _pendingSubmits.add(envelope);
      return;
    }
    _submitting = true;
    try {
      _processSubmit(envelope);
      while (_pendingSubmits.isNotEmpty) {
        _processSubmit(_pendingSubmits.removeAt(0));
      }
    } finally {
      _submitting = false;
    }
  }

  void _processSubmit(EventEnvelope envelope) {
    final seq = ++_seqCounter;
    final normalized = envelope.copyWith(sessionId: localSessionId, seqNo: seq);
    if (!_store.write(normalized)) {
      _seqCounter--;
      return;
    }
    for (final transport in List<EventTransport>.from(_transports)) {
      _safeTransportSend(transport, normalized);
    }
  }

  void _safeTransportSend(EventTransport transport, EventEnvelope envelope) {
    runZonedGuarded(
      () => transport.sendEvent(envelope),
      _onTransportError ?? (_, __) {},
    );
  }
}
