import 'package:devlens_protocol/devlens_protocol.dart';

abstract class NetworkEventSink {
  void sendEvent(EventEnvelope envelope);
  bool get isConnected;
}
