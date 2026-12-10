import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../custom/custom_event_processor.dart';
import '../custom/custom_event_repository.dart';
import '../pairing/pairing_service.dart';
import '../pairing/pairing_token.dart';
import '../session/debug_session.dart';
import '../session/session_manager.dart';
import '../transport/connected_client.dart';
import '../transport/connection_orchestrator.dart';
import '../transport/transport_config.dart';
import '../transport/transport_server.dart';
import '../transport/transport_state.dart';
import 'network_provider.dart';
import 'storage_provider.dart';

final transportConfigProvider = Provider<TransportConfig>((ref) {
  return const TransportConfig();
});

final transportServerProvider = Provider<DevLensTransportServer>((ref) {
  final config = ref.watch(transportConfigProvider);
  final server = DevLensTransportServer(
    config: config,
    log: Logger('TransportServer'),
  );
  ref.onDispose(() => server.dispose());
  return server;
});

final pairingServiceProvider = Provider<PairingService>((ref) {
  final config = ref.watch(transportConfigProvider);
  final service = PairingService(
    config: config,
    log: Logger('PairingService'),
  );
  ref.onDispose(() => service.dispose());
  return service;
});

final sessionManagerProvider = Provider<SessionManager>((ref) {
  final repo = ref.watch(sessionRepositoryProvider);
  final manager = SessionManager(
    repository: repo,
    log: Logger('SessionManager'),
  );
  ref.onDispose(() => manager.dispose());
  return manager;
});

final customEventRepositoryProvider = Provider<CustomEventRepository>((ref) {
  return CustomEventRepository(
    db: ref.watch(appDatabaseProvider),
    log: Logger('CustomEventRepository'),
  );
});

final customEventProcessorProvider = Provider<CustomEventProcessor>((ref) {
  return CustomEventProcessor(
    repository: ref.watch(customEventRepositoryProvider),
    timelineProcessor: ref.watch(timelineProcessorProvider),
    log: Logger('CustomEventProcessor'),
  );
});

final connectionOrchestratorProvider = Provider<ConnectionOrchestrator>((ref) {
  final orchestrator = ConnectionOrchestrator(
    server: ref.watch(transportServerProvider),
    pairingService: ref.watch(pairingServiceProvider),
    sessionManager: ref.watch(sessionManagerProvider),
    networkEventProcessor: ref.watch(networkEventProcessorProvider),
    logEventProcessor: ref.watch(logEventProcessorProvider),
    performanceEventProcessor: ref.watch(performanceEventProcessorProvider),
    deviceEventProcessor: ref.watch(deviceEventProcessorProvider),
    databaseEventProcessor: ref.watch(databaseEventProcessorProvider),
    customEventProcessor: ref.watch(customEventProcessorProvider),
    log: Logger('ConnectionOrchestrator'),
  );
  orchestrator.start();
  ref.onDispose(() => orchestrator.dispose());
  return orchestrator;
});

final transportStateProvider = StreamProvider<TransportState>((ref) {
  final server = ref.watch(transportServerProvider);
  return server.stateStream;
});

final connectedClientsProvider = StreamProvider<List<ConnectedClient>>((ref) {
  final orchestrator = ref.watch(connectionOrchestratorProvider);
  return orchestrator.clientsStream;
});

final pairingStateProvider = StreamProvider<PairingState>((ref) {
  final service = ref.watch(pairingServiceProvider);
  return service.stateStream;
});

final currentPairingTokenProvider = StateProvider<PairingToken?>((ref) => null);

final activeSessionsProvider = StreamProvider<List<DebugSession>>((ref) async* {
  final manager = ref.watch(sessionManagerProvider);
  final sessions = <DebugSession>[];

  yield sessions;

  await for (final created in manager.sessionCreated) {
    sessions.add(created);
    yield List.unmodifiable(sessions);
  }
});

final connectedDeviceCountProvider = Provider<int>((ref) {
  final clients = ref.watch(connectedClientsProvider);
  return clients.whenOrNull(data: (list) => list.length) ?? 0;
});

final sessionHistoryProvider = FutureProvider<List<DebugSession>>((ref) async {
  final manager = ref.watch(sessionManagerProvider);
  return manager.getSessionHistory();
});

final connectionDiagnosticsProvider = Provider<ConnectionDiagnostics>((ref) {
  final transportState = ref.watch(transportStateProvider);
  final clients = ref.watch(connectedClientsProvider);
  final activeSessions = ref.watch(activeSessionsProvider);

  return ConnectionDiagnostics(
    serverState: transportState.valueOrNull,
    connectedClients: clients.valueOrNull?.length ?? 0,
    activeSessions: activeSessions.valueOrNull?.length ?? 0,
  );
});

class ConnectionDiagnostics {
  const ConnectionDiagnostics({
    required this.serverState,
    required this.connectedClients,
    required this.activeSessions,
  });

  final TransportState? serverState;
  final int connectedClients;
  final int activeSessions;

  bool get isListening => serverState is TransportListening;
  bool get hasError => serverState is TransportError;

  String get statusLabel {
    return switch (serverState) {
      TransportListening s => 'Listening on :${s.port}',
      TransportStarting() => 'Starting...',
      TransportError e => 'Error: ${e.message}',
      TransportStopped() => 'Stopped',
      null => 'Unknown',
    };
  }
}
