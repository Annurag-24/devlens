import 'package:devlens_protocol/devlens_protocol.dart';

abstract class EventTransport {
  void sendEvent(EventEnvelope envelope);
  bool get isConnected;
}
