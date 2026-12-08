import 'package:devlens_desktop/core/session/app_info.dart';
import 'package:devlens_desktop/core/session/debug_session.dart';
import 'package:devlens_desktop/core/session/device_info.dart';
import 'package:devlens_desktop/core/storage/repositories/in_memory_session_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

void main() {
  late InMemorySessionRepository repo;

  DebugSession makeSession({String? id}) {
    final sessionId = id ?? const Uuid().v4();
    final now = DateTime.now();
    return DebugSession(
      sessionId: sessionId,
      deviceInfo: DeviceInfo(
        deviceId: 'dev-1',
        displayName: 'iPhone 15',
        platform: 'flutter',
        osVersion: 'iOS 17',
        deviceModel: 'iPhone 15',
        firstSeen: now,
        lastSeen: now,
      ),
      appInfo: AppInfo(
        appId: 'com.example.app',
        appName: 'Test App',
        appVersion: '1.0.0',
        platform: 'flutter',
        lastConnected: now,
      ),
      startedAt: now,
      status: SessionStatus.active,
      sdkVersion: '0.1.0',
      protocolVersion: '1.0',
      clientId: 'client-1',
    );
  }

  setUp(() {
    repo = InMemorySessionRepository();
  });

  group('InMemorySessionRepository', () {
    test('createSession and getRecentSessions roundtrip', () async {
      final s = makeSession();
      await repo.createSession(s);
      final sessions = await repo.getRecentSessions();
      expect(sessions.any((r) => r.sessionId == s.sessionId), isTrue);
    });

    test('getRecentSessions returns all sessions', () async {
      await repo.createSession(makeSession());
      await repo.createSession(makeSession());
      final sessions = await repo.getRecentSessions();
      expect(sessions.length, equals(2));
    });

    test('terminateSession updates status', () async {
      final s = makeSession();
      await repo.createSession(s);
      await repo.terminateSession(s.sessionId, DateTime.now());
      final sessions = await repo.getRecentSessions();
      final updated = sessions.firstWhere((r) => r.sessionId == s.sessionId);
      expect(updated.status, equals(SessionStatus.terminated));
    });

    test('terminateSession is no-op for unknown id', () async {
      await repo.terminateSession('nonexistent', DateTime.now());
      final sessions = await repo.getRecentSessions();
      expect(sessions, isEmpty);
    });
  });
}
