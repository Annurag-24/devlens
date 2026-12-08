abstract final class MessageType {
  static const String sessionHello = 'session.hello';
  static const String sessionAck = 'session.ack';
  static const String heartbeatPing = 'heartbeat.ping';
  static const String heartbeatPong = 'heartbeat.pong';
  static const String eventData = 'event.data';
  static const String sessionBye = 'session.bye';
}
