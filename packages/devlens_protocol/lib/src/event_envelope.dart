import 'dart:convert';

import 'event_module.dart';

Map<String, dynamic> _deepFreeze(Map<String, dynamic> map) {
  return Map.unmodifiable(
    map.map((key, value) => MapEntry(key, _freezeValue(value))),
  );
}

dynamic _freezeValue(dynamic value) {
  if (value is Map<String, dynamic>) return _deepFreeze(value);
  if (value is Map) {
    return Map.unmodifiable(
      value.map<dynamic, dynamic>((k, v) => MapEntry(k, _freezeValue(v))),
    );
  }
  if (value is List) return List.unmodifiable(value.map(_freezeValue));
  return value;
}

class EventEnvelope {
  EventEnvelope({
    required this.protocolVersion,
    required this.sessionId,
    required this.deviceId,
    required this.eventId,
    this.correlationId,
    required this.module,
    required this.eventType,
    required this.timestamp,
    required Map<String, dynamic> payload,
    this.seqNo,
    this.truncated = false,
  }) : payload = _deepFreeze(payload);

  final String protocolVersion;
  final String sessionId;
  final String deviceId;
  final String eventId;
  final String? correlationId;
  final EventModule module;
  final String eventType;
  final DateTime timestamp;
  final Map<String, dynamic> payload;
  final int? seqNo;
  final bool truncated;

  int? _byteSize;
  int get byteSize => _byteSize ??= utf8.encode(jsonEncode(toJson())).length;

  EventEnvelope copyWith({
    String? sessionId,
    int? seqNo,
    bool? truncated,
    Map<String, dynamic>? payload,
  }) {
    return EventEnvelope(
      protocolVersion: protocolVersion,
      sessionId: sessionId ?? this.sessionId,
      deviceId: deviceId,
      eventId: eventId,
      correlationId: correlationId,
      module: module,
      eventType: eventType,
      timestamp: timestamp,
      payload: payload ?? this.payload,
      seqNo: seqNo ?? this.seqNo,
      truncated: truncated ?? this.truncated,
    );
  }

  factory EventEnvelope.fromJson(Map<String, dynamic> json) {
    return EventEnvelope(
      protocolVersion: json['protocolVersion'] as String,
      sessionId: json['sessionId'] as String,
      deviceId: json['deviceId'] as String,
      eventId: json['eventId'] as String,
      correlationId: json['correlationId'] as String?,
      module: EventModule.fromString(json['module'] as String),
      eventType: json['eventType'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      payload: Map<String, dynamic>.from(json['payload'] as Map),
      seqNo: json['seqNo'] as int?,
      truncated: (json['truncated'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'protocolVersion': protocolVersion,
      'sessionId': sessionId,
      'deviceId': deviceId,
      'eventId': eventId,
      if (correlationId != null) 'correlationId': correlationId,
      'module': module.name,
      'eventType': eventType,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'payload': payload,
      if (seqNo != null) 'seqNo': seqNo,
      if (truncated) 'truncated': truncated,
    };
  }
}
