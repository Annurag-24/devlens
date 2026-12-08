enum SessionAckResult { accepted, rejected }

class SessionAck {
  const SessionAck({
    required this.result,
    this.sessionId,
    required this.desktopInstanceId,
    required this.negotiatedProtocolVersion,
    this.acceptedCapabilities = const [],
    required this.serverTimestamp,
    this.errorCode,
    this.errorMessage,
  });

  factory SessionAck.fromJson(Map<String, dynamic> json) {
    return SessionAck(
      result: json['result'] == 'accepted'
          ? SessionAckResult.accepted
          : SessionAckResult.rejected,
      sessionId: json['sessionId'] as String?,
      desktopInstanceId: json['desktopInstanceId'] as String,
      negotiatedProtocolVersion: json['negotiatedProtocolVersion'] as String,
      acceptedCapabilities: (json['acceptedCapabilities'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      serverTimestamp: DateTime.parse(json['serverTimestamp'] as String),
      errorCode: json['errorCode'] as String?,
      errorMessage: json['errorMessage'] as String?,
    );
  }

  final SessionAckResult result;
  final String? sessionId;
  final String desktopInstanceId;
  final String negotiatedProtocolVersion;
  final List<String> acceptedCapabilities;
  final DateTime serverTimestamp;
  final String? errorCode;
  final String? errorMessage;

  Map<String, dynamic> toJson() => {
        'result': result.name,
        if (sessionId != null) 'sessionId': sessionId,
        'desktopInstanceId': desktopInstanceId,
        'negotiatedProtocolVersion': negotiatedProtocolVersion,
        'acceptedCapabilities': acceptedCapabilities,
        'serverTimestamp': serverTimestamp.toUtc().toIso8601String(),
        if (errorCode != null) 'errorCode': errorCode,
        if (errorMessage != null) 'errorMessage': errorMessage,
      };
}

abstract final class SessionErrorCodes {
  static const String unsupportedProtocol = 'UNSUPPORTED_PROTOCOL';
  static const String invalidPairingToken = 'INVALID_PAIRING_TOKEN';
  static const String expiredPairingToken = 'EXPIRED_PAIRING_TOKEN';
  static const String pairingNotEnabled = 'PAIRING_NOT_ENABLED';
  static const String internalError = 'INTERNAL_ERROR';
}
