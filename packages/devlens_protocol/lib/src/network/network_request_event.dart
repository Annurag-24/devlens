class NetworkRequestEvent {
  const NetworkRequestEvent({
    required this.requestId,
    required this.method,
    required this.url,
    required this.scheme,
    required this.host,
    required this.port,
    required this.path,
    this.queryParameters = const {},
    this.requestHeaders = const {},
    this.requestBody,
    this.requestBodyTruncated = false,
    this.requestBodySize,
    required this.requestTimestamp,
    required this.captureAdapter,
    this.sdkVersion = '',
    this.platform = '',
    this.appVersion = '',
  });

  final String requestId;
  final String method;
  final String url;
  final String scheme;
  final String host;
  final int port;
  final String path;
  final Map<String, String> queryParameters;
  final Map<String, String> requestHeaders;
  final String? requestBody;
  final bool requestBodyTruncated;
  final int? requestBodySize;
  final DateTime requestTimestamp;
  final String captureAdapter;
  final String sdkVersion;
  final String platform;
  final String appVersion;

  factory NetworkRequestEvent.fromJson(Map<String, dynamic> json) {
    return NetworkRequestEvent(
      requestId: json['requestId'] as String,
      method: json['method'] as String,
      url: json['url'] as String,
      scheme: json['scheme'] as String,
      host: json['host'] as String,
      port: json['port'] as int,
      path: json['path'] as String,
      queryParameters: _toStringMap(json['queryParameters']),
      requestHeaders: _toStringMap(json['requestHeaders']),
      requestBody: json['requestBody'] as String?,
      requestBodyTruncated: json['requestBodyTruncated'] as bool? ?? false,
      requestBodySize: json['requestBodySize'] as int?,
      requestTimestamp: DateTime.parse(json['requestTimestamp'] as String),
      captureAdapter: json['captureAdapter'] as String? ?? '',
      sdkVersion: json['sdkVersion'] as String? ?? '',
      platform: json['platform'] as String? ?? '',
      appVersion: json['appVersion'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'requestId': requestId,
        'method': method,
        'url': url,
        'scheme': scheme,
        'host': host,
        'port': port,
        'path': path,
        'queryParameters': queryParameters,
        'requestHeaders': requestHeaders,
        if (requestBody != null) 'requestBody': requestBody,
        'requestBodyTruncated': requestBodyTruncated,
        if (requestBodySize != null) 'requestBodySize': requestBodySize,
        'requestTimestamp': requestTimestamp.toUtc().toIso8601String(),
        'captureAdapter': captureAdapter,
        'sdkVersion': sdkVersion,
        'platform': platform,
        'appVersion': appVersion,
      };

  static Map<String, String> _toStringMap(dynamic value) {
    if (value == null) return const {};
    return Map<String, String>.from(value as Map);
  }
}
