class DatabaseConnectionRecord {
  const DatabaseConnectionRecord({
    required this.connectionId,
    required this.sessionId,
    required this.deviceId,
    required this.databaseId,
    required this.databaseName,
    required this.engine,
    required this.adapterName,
    this.schemaVersion,
    required this.status,
    required this.connectedAt,
    this.disconnectedAt,
  });

  final String connectionId;
  final String sessionId;
  final String deviceId;
  final String databaseId;
  final String databaseName;
  final String engine;
  final String adapterName;
  final int? schemaVersion;
  final String status;
  final DateTime connectedAt;
  final DateTime? disconnectedAt;

  factory DatabaseConnectionRecord.fromRow(Map<String, Object?> row) {
    return DatabaseConnectionRecord(
      connectionId: row['connection_id'] as String,
      sessionId: row['session_id'] as String,
      deviceId: row['device_id'] as String,
      databaseId: row['database_id'] as String,
      databaseName: row['database_name'] as String,
      engine: row['engine'] as String,
      adapterName: row['adapter_name'] as String,
      schemaVersion: row['schema_version'] as int?,
      status: row['status'] as String,
      connectedAt: DateTime.fromMillisecondsSinceEpoch(
          row['connected_at'] as int,
          isUtc: true),
      disconnectedAt: row['disconnected_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(row['disconnected_at'] as int,
              isUtc: true)
          : null,
    );
  }

  Map<String, Object?> toRow() {
    return {
      'connection_id': connectionId,
      'session_id': sessionId,
      'device_id': deviceId,
      'database_id': databaseId,
      'database_name': databaseName,
      'engine': engine,
      'adapter_name': adapterName,
      'schema_version': schemaVersion,
      'status': status,
      'connected_at': connectedAt.millisecondsSinceEpoch,
      'disconnected_at': disconnectedAt?.millisecondsSinceEpoch,
    };
  }

  DatabaseConnectionRecord copyWith(
      {String? status, DateTime? disconnectedAt}) {
    return DatabaseConnectionRecord(
      connectionId: connectionId,
      sessionId: sessionId,
      deviceId: deviceId,
      databaseId: databaseId,
      databaseName: databaseName,
      engine: engine,
      adapterName: adapterName,
      schemaVersion: schemaVersion,
      status: status ?? this.status,
      connectedAt: connectedAt,
      disconnectedAt: disconnectedAt ?? this.disconnectedAt,
    );
  }
}
