class SessionHello {
  const SessionHello({
    required this.protocolVersion,
    required this.sdkVersion,
    required this.deviceId,
    required this.appId,
    required this.appName,
    required this.appVersion,
    required this.platform,
    required this.osVersion,
    required this.deviceModel,
    required this.sessionRequestId,
    required this.pairingToken,
    this.capabilities = const [],
  });

  factory SessionHello.fromJson(Map<String, dynamic> json) {
    return SessionHello(
      protocolVersion: json['protocolVersion'] as String,
      sdkVersion: json['sdkVersion'] as String,
      deviceId: json['deviceId'] as String,
      appId: json['appId'] as String,
      appName: json['appName'] as String,
      appVersion: json['appVersion'] as String,
      platform: json['platform'] as String,
      osVersion: json['osVersion'] as String,
      deviceModel: json['deviceModel'] as String,
      sessionRequestId: json['sessionRequestId'] as String,
      pairingToken: json['pairingToken'] as String,
      capabilities: (json['capabilities'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
    );
  }

  final String protocolVersion;
  final String sdkVersion;
  final String deviceId;
  final String appId;
  final String appName;
  final String appVersion;
  final String platform;
  final String osVersion;
  final String deviceModel;
  final String sessionRequestId;
  final String pairingToken;
  final List<String> capabilities;

  Map<String, dynamic> toJson() => {
        'protocolVersion': protocolVersion,
        'sdkVersion': sdkVersion,
        'deviceId': deviceId,
        'appId': appId,
        'appName': appName,
        'appVersion': appVersion,
        'platform': platform,
        'osVersion': osVersion,
        'deviceModel': deviceModel,
        'sessionRequestId': sessionRequestId,
        'pairingToken': pairingToken,
        'capabilities': capabilities,
      };

  List<String> validate() {
    final errors = <String>[];
    if (protocolVersion.isEmpty) errors.add('protocolVersion is required');
    if (sdkVersion.isEmpty) errors.add('sdkVersion is required');
    if (deviceId.isEmpty) errors.add('deviceId is required');
    if (appId.isEmpty) errors.add('appId is required');
    if (appName.isEmpty) errors.add('appName is required');
    if (appVersion.isEmpty) errors.add('appVersion is required');
    if (platform.isEmpty) errors.add('platform is required');
    if (osVersion.isEmpty) errors.add('osVersion is required');
    if (deviceModel.isEmpty) errors.add('deviceModel is required');
    if (sessionRequestId.isEmpty) errors.add('sessionRequestId is required');
    if (pairingToken.isEmpty) errors.add('pairingToken is required');
    return errors;
  }
}
