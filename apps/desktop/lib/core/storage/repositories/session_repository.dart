import '../../session/app_info.dart';
import '../../session/debug_session.dart';
import '../../session/device_info.dart';

abstract class SessionRepository {
  Future<void> upsertDevice(DeviceInfo device);
  Future<void> upsertApp(AppInfo app);
  Future<String> createSession(DebugSession session);
  Future<void> terminateSession(String sessionId, DateTime endedAt);
  Future<List<DebugSession>> getRecentSessions({int limit = 50});
  Future<void> close();
}
