class DatabaseConnectionEvent {
  const DatabaseConnectionEvent({
    required this.eventId,
    required this.sessionId,
    required this.deviceId,
    required this.databaseId,
    required this.databaseName,
    required this.engine,
    required this.adapterName,
    this.schemaVersion,
    required this.status,
    required this.timestamp,
    this.correlationId,
    required this.sdkVersion,
    required this.sequence,
  });

  final String eventId;
  final String sessionId;
  final String deviceId;
  final String databaseId;
  final String databaseName;
  final String engine;
  final String adapterName;
  final int? schemaVersion;
  final String status;
  final DateTime timestamp;
  final String? correlationId;
  final String sdkVersion;
  final int sequence;

  factory DatabaseConnectionEvent.fromJson(Map<String, dynamic> json) {
    return DatabaseConnectionEvent(
      eventId: json['eventId'] as String,
      sessionId: json['sessionId'] as String,
      deviceId: json['deviceId'] as String,
      databaseId: json['databaseId'] as String,
      databaseName: json['databaseName'] as String,
      engine: json['engine'] as String,
      adapterName: json['adapterName'] as String,
      schemaVersion: json['schemaVersion'] as int?,
      status: json['status'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      correlationId: json['correlationId'] as String?,
      sdkVersion: json['sdkVersion'] as String? ?? '',
      sequence: json['sequence'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'eventId': eventId,
        'sessionId': sessionId,
        'deviceId': deviceId,
        'databaseId': databaseId,
        'databaseName': databaseName,
        'engine': engine,
        'adapterName': adapterName,
        if (schemaVersion != null) 'schemaVersion': schemaVersion,
        'status': status,
        'timestamp': timestamp.toUtc().toIso8601String(),
        if (correlationId != null) 'correlationId': correlationId,
        'sdkVersion': sdkVersion,
        'sequence': sequence,
      };

  List<String> validate() {
    final errors = <String>[];
    if (eventId.isEmpty) errors.add('eventId is required');
    if (sessionId.isEmpty) errors.add('sessionId is required');
    if (deviceId.isEmpty) errors.add('deviceId is required');
    if (databaseId.isEmpty) errors.add('databaseId is required');
    if (databaseName.isEmpty) errors.add('databaseName is required');
    return errors;
  }
}
