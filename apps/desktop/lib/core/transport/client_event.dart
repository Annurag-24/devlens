import 'package:devlens_protocol/devlens_protocol.dart';

sealed class ClientEvent {
  const ClientEvent();
}

final class ClientConnected extends ClientEvent {
  const ClientConnected({required this.clientId, required this.connectedAt});

  final String clientId;
  final DateTime connectedAt;
}

final class ClientDisconnected extends ClientEvent {
  const ClientDisconnected({required this.clientId, this.reason});

  final String clientId;
  final String? reason;
}

final class ClientMessageReceived extends ClientEvent {
  const ClientMessageReceived({required this.clientId, required this.envelope});

  final String clientId;
  final MessageEnvelope envelope;
}

final class ClientError extends ClientEvent {
  const ClientError({required this.clientId, required this.error});

  final String clientId;
  final String error;
}

final class ClientEventEnvelopeReceived extends ClientEvent {
  const ClientEventEnvelopeReceived({
    required this.clientId,
    required this.eventEnvelope,
  });

  final String clientId;
  final EventEnvelope eventEnvelope;
}
