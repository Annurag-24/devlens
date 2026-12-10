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
    final normalized = envelope.copyWith(
      sessionId: localSessionId,
      seqNo: seq,
    );
    _store.write(normalized);
    for (final transport in List<EventTransport>.from(_transports)) {
      _safeTransportSend(transport, normalized);
    }
  }

  Future<void> _safeTransportSend(
      EventTransport transport, EventEnvelope envelope) async {
    try {
      transport.sendEvent(envelope);
    } catch (err) {
      // ignore: avoid_print
      print('[devlens_core] transport error: $err');
    }
  }
}
