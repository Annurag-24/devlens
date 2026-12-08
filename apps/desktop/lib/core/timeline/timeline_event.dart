enum TimelineSeverityLevel { debug, info, warning, error }

class TimelineEvent {
  const TimelineEvent({
    required this.id,
    required this.sessionId,
    required this.eventType,
    required this.sourceModule,
    required this.sourceEventId,
    this.correlationId,
    required this.timestamp,
    required this.title,
    required this.summary,
    required this.severity,
    this.metadataJson = '{}',
  });

  final String id;
  final String sessionId;
  final String eventType;
  final String sourceModule;
  final String sourceEventId;
  final String? correlationId;
  final DateTime timestamp;
  final String title;
  final String summary;
  final TimelineSeverityLevel severity;
  final String metadataJson;

  factory TimelineEvent.fromMap(Map<String, dynamic> map) {
    return TimelineEvent(
      id: map['id'] as String,
      sessionId: map['session_id'] as String,
      eventType: map['event_type'] as String,
      sourceModule: map['source_module'] as String,
      sourceEventId: map['source_event_id'] as String,
      correlationId: map['correlation_id'] as String?,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int,
          isUtc: true),
      title: map['title'] as String,
      summary: map['summary'] as String,
      severity: _parseSeverity(map['severity'] as String),
      metadataJson: map['metadata_json'] as String? ?? '{}',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'session_id': sessionId,
      'event_type': eventType,
      'source_module': sourceModule,
      'source_event_id': sourceEventId,
      'correlation_id': correlationId,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'title': title,
      'summary': summary,
      'severity': severity.name,
      'metadata_json': metadataJson,
    };
  }

  static TimelineSeverityLevel _parseSeverity(String s) {
    return TimelineSeverityLevel.values.firstWhere(
      (v) => v.name == s,
      orElse: () => TimelineSeverityLevel.info,
    );
  }
}
