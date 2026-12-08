class CustomEventRecord {
  const CustomEventRecord({
    required this.id,
    required this.sessionId,
    required this.eventId,
    required this.eventName,
    required this.eventType,
    this.category,
    this.description,
    required this.attributesJson,
    this.correlationId,
    this.sdkVersion,
    required this.timestamp,
  });

  final int id;
  final String sessionId;
  final String eventId;
  final String eventName;
  final String eventType;
  final String? category;
  final String? description;
  final String attributesJson;
  final String? correlationId;
  final String? sdkVersion;
  final DateTime timestamp;

  factory CustomEventRecord.fromMap(Map<String, dynamic> map) =>
      CustomEventRecord(
        id: map['id'] as int,
        sessionId: map['session_id'] as String,
        eventId: map['event_id'] as String,
        eventName: map['event_name'] as String,
        eventType: map['event_type'] as String,
        category: map['category'] as String?,
        description: map['description'] as String?,
        attributesJson: map['attributes_json'] as String,
        correlationId: map['correlation_id'] as String?,
        sdkVersion: map['sdk_version'] as String?,
        timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int,
            isUtc: true),
      );
}
