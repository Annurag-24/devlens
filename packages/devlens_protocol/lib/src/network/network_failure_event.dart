enum NetworkFailureType {
  timeout,
  connectionRefused,
  dnsFailure,
  tlsFailure,
  socketError,
  cancelled,
  unknown;

  static NetworkFailureType fromString(String value) {
    return NetworkFailureType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => NetworkFailureType.unknown,
    );
  }
}

class NetworkFailureEvent {
  const NetworkFailureEvent({
    required this.requestId,
    required this.failureType,
    required this.errorMessage,
    required this.failureTimestamp,
    this.durationMs,
  });

  final String requestId;
  final NetworkFailureType failureType;
  final String errorMessage;
  final DateTime failureTimestamp;
  final int? durationMs;

  factory NetworkFailureEvent.fromJson(Map<String, dynamic> json) {
    return NetworkFailureEvent(
      requestId: json['requestId'] as String,
      failureType:
          NetworkFailureType.fromString(json['failureType'] as String? ?? ''),
      errorMessage: json['errorMessage'] as String,
      failureTimestamp: DateTime.parse(json['failureTimestamp'] as String),
      durationMs: json['durationMs'] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        'requestId': requestId,
        'failureType': failureType.name,
        'errorMessage': errorMessage,
        'failureTimestamp': failureTimestamp.toUtc().toIso8601String(),
        if (durationMs != null) 'durationMs': durationMs,
      };
}
