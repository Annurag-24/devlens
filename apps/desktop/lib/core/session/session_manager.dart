import 'dart:async';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';
import 'package:uuid/uuid.dart';

import '../storage/repositories/session_repository.dart';
import 'app_info.dart';
import 'debug_session.dart';
import 'device_info.dart';

class SessionManager {
  SessionManager({required SessionRepository repository, required Logger log})
      : _repository = repository,
        _log = log;

  final SessionRepository _repository;
  final Logger _log;
  final _uuid = const Uuid();

  final _activeSessions = <String, DebugSession>{};
  final _clientToSession = <String, String>{};

  final _sessionCreatedController = StreamController<DebugSession>.broadcast();
  final _sessionTerminatedController =
      StreamController<DebugSession>.broadcast();

  Map<String, DebugSession> get activeSessions =>
      Map.unmodifiable(_activeSessions);

  Stream<DebugSession> get sessionCreated => _sessionCreatedController.stream;
  Stream<DebugSession> get sessionTerminated =>
      _sessionTerminatedController.stream;

  Future<DebugSession> createSession({
    required SessionHello hello,
    required String clientId,
  }) async {
    final deviceInfo = DeviceInfo.fromSessionHello(hello);
    final appInfo = AppInfo.fromSessionHello(hello);
    final sessionId = _uuid.v4();

    final session = DebugSession(
      sessionId: sessionId,
      deviceInfo: deviceInfo,
      appInfo: appInfo,
      startedAt: DateTime.now(),
      status: SessionStatus.active,
      sdkVersion: hello.sdkVersion,
      protocolVersion: hello.protocolVersion,
      clientId: clientId,
    );

    _activeSessions[sessionId] = session;
    _clientToSession[clientId] = sessionId;

    try {
      await _repository.upsertDevice(deviceInfo);
      await _repository.upsertApp(appInfo);
      await _repository.createSession(session);
    } catch (e) {
      _log.severe('Failed to persist session $sessionId: $e');
    }

    _log.info('Session created: $sessionId for device ${deviceInfo.deviceId}');
    _sessionCreatedController.add(session);
    return session;
  }

  Future<void> terminateSession(String sessionId, {String? reason}) async {
    final session = _activeSessions.remove(sessionId);
    if (session == null) return;

    _clientToSession.remove(session.clientId);

    final ended = session.copyWith(
      endedAt: DateTime.now(),
      status: SessionStatus.terminated,
    );

    try {
      await _repository.terminateSession(sessionId, ended.endedAt!);
    } catch (e) {
      _log.severe('Failed to persist session termination $sessionId: $e');
    }

    _log.info('Session terminated: $sessionId reason=${reason ?? 'none'}');
    _sessionTerminatedController.add(ended);
  }

  Future<void> handleClientDisconnect(String clientId) async {
    final sessionId = _clientToSession[clientId];
    if (sessionId != null) {
      await terminateSession(sessionId, reason: 'client_disconnected');
    }
  }

  Future<List<DebugSession>> getSessionHistory({int limit = 50}) async {
    try {
      return await _repository.getRecentSessions(limit: limit);
    } catch (e) {
      _log.severe('Failed to load session history: $e');
      return [];
    }
  }

  void dispose() {
    _sessionCreatedController.close();
    _sessionTerminatedController.close();
  }
}
