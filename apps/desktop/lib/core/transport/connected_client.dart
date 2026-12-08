enum ClientPairingState { pending, paired, rejected }

class ConnectedClient {
  const ConnectedClient({
    required this.clientId,
    required this.connectedAt,
    this.deviceId,
    this.sessionId,
    this.pairingState = ClientPairingState.pending,
  });

  final String clientId;
  final DateTime connectedAt;
  final String? deviceId;
  final String? sessionId;
  final ClientPairingState pairingState;

  ConnectedClient copyWith({
    String? deviceId,
    String? sessionId,
    ClientPairingState? pairingState,
  }) {
    return ConnectedClient(
      clientId: clientId,
      connectedAt: connectedAt,
      deviceId: deviceId ?? this.deviceId,
      sessionId: sessionId ?? this.sessionId,
      pairingState: pairingState ?? this.pairingState,
    );
  }
}
