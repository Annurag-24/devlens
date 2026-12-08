import 'package:devlens_protocol/devlens_protocol.dart';

class AppInfo {
  const AppInfo({
    required this.appId,
    required this.appName,
    required this.appVersion,
    required this.platform,
    required this.lastConnected,
  });

  factory AppInfo.fromSessionHello(SessionHello hello) {
    return AppInfo(
      appId: hello.appId,
      appName: hello.appName,
      appVersion: hello.appVersion,
      platform: hello.platform,
      lastConnected: DateTime.now(),
    );
  }

  final String appId;
  final String appName;
  final String appVersion;
  final String platform;
  final DateTime lastConnected;
}
