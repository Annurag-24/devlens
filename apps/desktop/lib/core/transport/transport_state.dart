sealed class TransportState {
  const TransportState();
}

final class TransportStopped extends TransportState {
  const TransportStopped();
}

final class TransportStarting extends TransportState {
  const TransportStarting();
}

final class TransportListening extends TransportState {
  const TransportListening({required this.address, required this.port});

  final String address;
  final int port;
}

final class TransportError extends TransportState {
  const TransportError({required this.message, this.code});

  final String message;
  final String? code;
}
