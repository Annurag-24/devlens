import 'app_info.dart';
import 'device_info.dart';

enum SessionStatus { active, terminated, error }

class DebugSession {
  const DebugSession({
    required this.sessionId,
    required this.deviceInfo,
    required this.appInfo,
    required this.startedAt,
    this.endedAt,
    required this.status,
    required this.sdkVersion,
    required this.protocolVersion,
    this.clientId,
  });

  final String sessionId;
  final DeviceInfo deviceInfo;
  final AppInfo appInfo;
  final DateTime startedAt;
  final DateTime? endedAt;
  final SessionStatus status;
  final String sdkVersion;
  final String protocolVersion;
  final String? clientId;

  DebugSession copyWith({
    DateTime? endedAt,
    SessionStatus? status,
    String? clientId,
  }) {
    return DebugSession(
      sessionId: sessionId,
      deviceInfo: deviceInfo,
      appInfo: appInfo,
      startedAt: startedAt,
      endedAt: endedAt ?? this.endedAt,
      status: status ?? this.status,
      sdkVersion: sdkVersion,
      protocolVersion: protocolVersion,
      clientId: clientId ?? this.clientId,
    );
  }
}
