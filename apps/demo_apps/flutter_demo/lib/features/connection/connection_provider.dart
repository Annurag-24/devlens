import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ConnectionConfig {
  const ConnectionConfig({this.host = '127.0.0.1', this.port = 8765, this.pairingToken = ''});

  final String host;
  final int port;
  final String pairingToken;
}

final connectionConfigProvider = StateProvider<ConnectionConfig>((ref) => const ConnectionConfig());

/// Notifier that the connection screen updates directly after init/dispose.
final connectionStateProvider =
    StateNotifierProvider<ConnectionStateNotifier, AsyncValue<SdkConnectionState>>(
  (ref) => ConnectionStateNotifier(),
);

class ConnectionStateNotifier extends StateNotifier<AsyncValue<SdkConnectionState>> {
  ConnectionStateNotifier() : super(const AsyncData(SdkConnectionState.disconnected));

  void update(SdkConnectionState s) => state = AsyncData(s);
}
