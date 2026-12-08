import 'package:devlens_desktop/core/session/debug_session.dart';
import 'package:devlens_desktop/core/session/session_manager.dart';
import 'package:devlens_desktop/core/storage/repositories/in_memory_session_repository.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';

void main() {
  late SessionManager manager;

  SessionHello hello() => SessionHello(
        protocolVersion: ProtocolVersion.currentString,
        sdkVersion: '0.1.0',
        deviceId: 'dev-1',
        appId: 'app-1',
        appName: 'Test App',
        appVersion: '1.0.0',
        platform: 'flutter',
        osVersion: 'iOS 17',
        deviceModel: 'iPhone 15',
        sessionRequestId: 'req-1',
        pairingToken: 'token',
        capabilities: const [],
      );

  setUp(() {
    manager = SessionManager(
      repository: InMemorySessionRepository(),
      log: Logger('test'),
    );
  });

  tearDown(() => manager.dispose());

  group('SessionManager', () {
    test('no active sessions on start', () {
      expect(manager.activeSessions, isEmpty);
    });

    test('createSession adds to activeSessions', () async {
      await manager.createSession(hello: hello(), clientId: 'client-1');
      expect(manager.activeSessions.length, equals(1));
    });

    test('createSession returns active session', () async {
      final session = await manager.createSession(
        hello: hello(),
        clientId: 'client-1',
      );
      expect(session.status, equals(SessionStatus.active));
      expect(session.clientId, equals('client-1'));
    });

    test('terminateSession removes from activeSessions', () async {
      final session = await manager.createSession(
        hello: hello(),
        clientId: 'client-1',
      );
      await manager.terminateSession(session.sessionId);
      expect(manager.activeSessions, isEmpty);
    });

    test('handleClientDisconnect terminates matching session', () async {
      await manager.createSession(hello: hello(), clientId: 'client-1');
      await manager.handleClientDisconnect('client-1');
      expect(manager.activeSessions, isEmpty);
    });

    test('handleClientDisconnect is no-op for unknown client', () async {
      await manager.handleClientDisconnect('unknown');
      expect(manager.activeSessions, isEmpty);
    });

    test('sessionCreated stream emits on create', () async {
      final future = manager.sessionCreated.first;
      await manager.createSession(hello: hello(), clientId: 'client-1');
      final created = await future;
      expect(created.status, equals(SessionStatus.active));
    });

    test('sessionTerminated stream emits on terminate', () async {
      final session = await manager.createSession(
        hello: hello(),
        clientId: 'client-1',
      );
      final future = manager.sessionTerminated.first;
      await manager.terminateSession(session.sessionId);
      final terminated = await future;
      expect(terminated.sessionId, equals(session.sessionId));
    });

    test('getSessionHistory returns persisted sessions', () async {
      final s = await manager.createSession(
        hello: hello(),
        clientId: 'client-1',
      );
      await manager.terminateSession(s.sessionId);
      final history = await manager.getSessionHistory();
      expect(history.any((h) => h.sessionId == s.sessionId), isTrue);
    });
  });
}
