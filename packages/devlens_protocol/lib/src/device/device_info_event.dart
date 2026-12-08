class DeviceInfoEvent {
  const DeviceInfoEvent({
    required this.eventId,
    required this.sessionId,
    required this.timestamp,
    required this.deviceId,
    this.platform,
    this.osVersion,
    this.manufacturer,
    this.model,
    this.deviceName,
    this.physicalScreenWidth,
    this.physicalScreenHeight,
    this.devicePixelRatio,
    this.logicalScreenWidth,
    this.logicalScreenHeight,
    this.screenOrientation,
    this.locale,
    this.languageCode,
    this.countryCode,
    this.timezone,
    required this.appName,
    required this.appVersion,
    this.buildNumber,
    this.packageId,
    this.buildMode,
    this.flutterVersion,
    this.dartVersion,
    required this.sdkVersion,
    required this.sequence,
    this.correlationId,
  });

  final String eventId;
  final String sessionId;
  final DateTime timestamp;
  final String deviceId;
  final String? platform;
  final String? osVersion;
  final String? manufacturer;
  final String? model;
  final String? deviceName;
  final double? physicalScreenWidth;
  final double? physicalScreenHeight;
  final double? devicePixelRatio;
  final double? logicalScreenWidth;
  final double? logicalScreenHeight;

  /// 'portrait', 'landscape', or null if unknown.
  final String? screenOrientation;
  final String? locale;
  final String? languageCode;
  final String? countryCode;

  /// UTC offset string, e.g. 'UTC+05:30'. NOT a guaranteed IANA identifier —
  /// derived from [DateTime.timeZoneOffset].
  final String? timezone;

  final String appName;
  final String appVersion;
  final String? buildNumber;
  final String? packageId;

  /// 'debug', 'profile', or 'release'.
  final String? buildMode;

  /// null — not reliably available via stable public Flutter API.
  final String? flutterVersion;

  /// null — not reliably available via stable public Flutter API.
  final String? dartVersion;

  final String sdkVersion;
  final int sequence;
  final String? correlationId;

  factory DeviceInfoEvent.fromJson(Map<String, dynamic> json) {
    return DeviceInfoEvent(
      eventId: json['eventId'] as String,
      sessionId: json['sessionId'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      deviceId: json['deviceId'] as String,
      platform: json['platform'] as String?,
      osVersion: json['osVersion'] as String?,
      manufacturer: json['manufacturer'] as String?,
      model: json['model'] as String?,
      deviceName: json['deviceName'] as String?,
      physicalScreenWidth: (json['physicalScreenWidth'] as num?)?.toDouble(),
      physicalScreenHeight: (json['physicalScreenHeight'] as num?)?.toDouble(),
      devicePixelRatio: (json['devicePixelRatio'] as num?)?.toDouble(),
      logicalScreenWidth: (json['logicalScreenWidth'] as num?)?.toDouble(),
      logicalScreenHeight: (json['logicalScreenHeight'] as num?)?.toDouble(),
      screenOrientation: json['screenOrientation'] as String?,
      locale: json['locale'] as String?,
      languageCode: json['languageCode'] as String?,
      countryCode: json['countryCode'] as String?,
      timezone: json['timezone'] as String?,
      appName: json['appName'] as String,
      appVersion: json['appVersion'] as String,
      buildNumber: json['buildNumber'] as String?,
      packageId: json['packageId'] as String?,
      buildMode: json['buildMode'] as String?,
      flutterVersion: json['flutterVersion'] as String?,
      dartVersion: json['dartVersion'] as String?,
      sdkVersion: json['sdkVersion'] as String,
      sequence: json['sequence'] as int,
      correlationId: json['correlationId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'eventId': eventId,
      'sessionId': sessionId,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'deviceId': deviceId,
      if (platform != null) 'platform': platform,
      if (osVersion != null) 'osVersion': osVersion,
      if (manufacturer != null) 'manufacturer': manufacturer,
      if (model != null) 'model': model,
      if (deviceName != null) 'deviceName': deviceName,
      if (physicalScreenWidth != null)
        'physicalScreenWidth': physicalScreenWidth,
      if (physicalScreenHeight != null)
        'physicalScreenHeight': physicalScreenHeight,
      if (devicePixelRatio != null) 'devicePixelRatio': devicePixelRatio,
      if (logicalScreenWidth != null) 'logicalScreenWidth': logicalScreenWidth,
      if (logicalScreenHeight != null)
        'logicalScreenHeight': logicalScreenHeight,
      if (screenOrientation != null) 'screenOrientation': screenOrientation,
      if (locale != null) 'locale': locale,
      if (languageCode != null) 'languageCode': languageCode,
      if (countryCode != null) 'countryCode': countryCode,
      if (timezone != null) 'timezone': timezone,
      'appName': appName,
      'appVersion': appVersion,
      if (buildNumber != null) 'buildNumber': buildNumber,
      if (packageId != null) 'packageId': packageId,
      if (buildMode != null) 'buildMode': buildMode,
      if (flutterVersion != null) 'flutterVersion': flutterVersion,
      if (dartVersion != null) 'dartVersion': dartVersion,
      'sdkVersion': sdkVersion,
      'sequence': sequence,
      if (correlationId != null) 'correlationId': correlationId,
    };
  }

  List<String> validate() {
    final errors = <String>[];
    if (eventId.isEmpty) errors.add('eventId is required');
    if (sessionId.isEmpty) errors.add('sessionId is required');
    if (deviceId.isEmpty) errors.add('deviceId is required');
    if (appName.isEmpty) errors.add('appName is required');
    if (appVersion.isEmpty) errors.add('appVersion is required');
    if (sdkVersion.isEmpty) errors.add('sdkVersion is required');
    return errors;
  }
}
