class CustomEvent {
  const CustomEvent({
    required this.eventId,
    required this.eventName,
    required this.eventType,
    this.category,
    this.description,
    this.attributes = const {},
    this.correlationId,
    this.sdkVersion,
    required this.timestamp,
  });

  final String eventId;
  final String eventName;
  final String eventType;
  final String? category;
  final String? description;
  final Map<String, Object?> attributes;
  final String? correlationId;
  final String? sdkVersion;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'eventId': eventId,
        'eventName': eventName,
        'eventType': eventType,
        if (category != null) 'category': category,
        if (description != null) 'description': description,
        'attributes': attributes,
        if (correlationId != null) 'correlationId': correlationId,
        if (sdkVersion != null) 'sdkVersion': sdkVersion,
        'timestamp': timestamp.toUtc().toIso8601String(),
      };

  factory CustomEvent.fromJson(Map<String, dynamic> json) => CustomEvent(
        eventId: json['eventId'] as String,
        eventName: json['eventName'] as String,
        eventType: json['eventType'] as String,
        category: json['category'] as String?,
        description: json['description'] as String?,
        attributes: (json['attributes'] as Map<String, dynamic>?)
                ?.cast<String, Object?>() ??
            {},
        correlationId: json['correlationId'] as String?,
        sdkVersion: json['sdkVersion'] as String?,
        timestamp: DateTime.parse(json['timestamp'] as String),
      );
}
