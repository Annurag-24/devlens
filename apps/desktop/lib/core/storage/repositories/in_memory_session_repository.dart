import '../../session/app_info.dart';
import '../../session/debug_session.dart';
import '../../session/device_info.dart';
import 'session_repository.dart';

/// In-memory implementation used for tests and before the DB is ready.
class InMemorySessionRepository implements SessionRepository {
  final _sessions = <String, DebugSession>{};

  @override
  Future<void> upsertDevice(DeviceInfo device) async {}

  @override
  Future<void> upsertApp(AppInfo app) async {}

  @override
  Future<String> createSession(DebugSession session) async {
    _sessions[session.sessionId] = session;
    return session.sessionId;
  }

  @override
  Future<void> terminateSession(String sessionId, DateTime endedAt) async {
    final s = _sessions[sessionId];
    if (s != null) {
      _sessions[sessionId] = s.copyWith(
        endedAt: endedAt,
        status: SessionStatus.terminated,
      );
    }
  }

  @override
  Future<List<DebugSession>> getRecentSessions({int limit = 50}) async {
    return _sessions.values.toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }

  @override
  Future<void> close() async {}
}
