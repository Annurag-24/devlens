class NetworkResponseEvent {
  const NetworkResponseEvent({
    required this.requestId,
    required this.statusCode,
    this.responseHeaders = const {},
    this.responseBody,
    this.responseBodyTruncated = false,
    this.responseBodySize,
    required this.responseTimestamp,
    required this.durationMs,
  });

  final String requestId;
  final int statusCode;
  final Map<String, String> responseHeaders;
  final String? responseBody;
  final bool responseBodyTruncated;
  final int? responseBodySize;
  final DateTime responseTimestamp;
  final int durationMs;

  factory NetworkResponseEvent.fromJson(Map<String, dynamic> json) {
    return NetworkResponseEvent(
      requestId: json['requestId'] as String,
      statusCode: json['statusCode'] as int,
      responseHeaders: _toStringMap(json['responseHeaders']),
      responseBody: json['responseBody'] as String?,
      responseBodyTruncated: json['responseBodyTruncated'] as bool? ?? false,
      responseBodySize: json['responseBodySize'] as int?,
      responseTimestamp: DateTime.parse(json['responseTimestamp'] as String),
      durationMs: json['durationMs'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'requestId': requestId,
        'statusCode': statusCode,
        'responseHeaders': responseHeaders,
        if (responseBody != null) 'responseBody': responseBody,
        'responseBodyTruncated': responseBodyTruncated,
        if (responseBodySize != null) 'responseBodySize': responseBodySize,
        'responseTimestamp': responseTimestamp.toUtc().toIso8601String(),
        'durationMs': durationMs,
      };

  static Map<String, String> _toStringMap(dynamic value) {
    if (value == null) return const {};
    return Map<String, String>.from(value as Map);
  }
}
