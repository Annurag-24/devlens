import 'package:devlens_protocol/devlens_protocol.dart';

abstract class EventIngress {
  void submit(EventEnvelope envelope);
}
