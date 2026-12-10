import 'package:devlens_protocol/devlens_protocol.dart';

@Deprecated('Use EventIngress from devlens_core instead. NetworkEventSink will be removed in a future release.')
abstract class NetworkEventSink {
  void sendEvent(EventEnvelope envelope);
  bool get isConnected;
}
