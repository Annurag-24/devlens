import 'dart:async';

import 'package:devlens_protocol/devlens_protocol.dart';

import 'event_ingress.dart';
import 'event_store.dart';
import 'event_transport.dart';

class LocalEventPipeline implements EventIngress {
  LocalEventPipeline({
    required this.localSessionId,
    required EventStore store,
  }) : _store = store;

  final String localSessionId;
  final EventStore _store;
  final List<EventTransport> _transports = [];
  int _seqCounter = 0;

  void addTransport(EventTransport transport) => _transports.add(transport);
  void removeTransport(EventTransport transport) => _transports.remove(transport);

  @override
  void submit(EventEnvelope envelope) {
    final seq = ++_seqCounter;
    final normalized = envelope.copyWith(sessionId: localSessionId, seqNo: seq);
    if (!_store.write(normalized)) {
      _seqCounter--; // roll back — duplicate was dropped
      return;
    }
    for (final transport in List<EventTransport>.from(_transports)) {
      _safeTransportSend(transport, normalized);
    }
  }

  void _safeTransportSend(EventTransport transport, EventEnvelope envelope) {
    runZonedGuarded(
      () => transport.sendEvent(envelope),
      // ignore: avoid_print
      (err, _) => print('[devlens_core] transport error: $err'),
    );
  }
}
