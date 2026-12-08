import 'package:devlens_protocol/devlens_protocol.dart';

class DeviceInfo {
  const DeviceInfo({
    required this.deviceId,
    required this.displayName,
    required this.platform,
    required this.deviceModel,
    required this.osVersion,
    required this.firstSeen,
    required this.lastSeen,
  });

  factory DeviceInfo.fromSessionHello(SessionHello hello) {
    final now = DateTime.now();
    return DeviceInfo(
      deviceId: hello.deviceId,
      displayName: hello.deviceModel,
      platform: hello.platform,
      deviceModel: hello.deviceModel,
      osVersion: hello.osVersion,
      firstSeen: now,
      lastSeen: now,
    );
  }

  final String deviceId;
  final String displayName;
  final String platform;
  final String deviceModel;
  final String osVersion;
  final DateTime firstSeen;
  final DateTime lastSeen;

  DeviceInfo copyWith({DateTime? lastSeen}) => DeviceInfo(
        deviceId: deviceId,
        displayName: displayName,
        platform: platform,
        deviceModel: deviceModel,
        osVersion: osVersion,
        firstSeen: firstSeen,
        lastSeen: lastSeen ?? this.lastSeen,
      );
}
