enum DatabaseQueryOperation {
  select,
  insert,
  update,
  delete,
  createTable,
  dropTable,
  transaction,
  pragma,
  other;

  static DatabaseQueryOperation fromString(String value) {
    return DatabaseQueryOperation.values.firstWhere(
      (o) => o.name == value,
      orElse: () => DatabaseQueryOperation.other,
    );
  }
}

enum DatabaseQueryStatus {
  success,
  error;

  static DatabaseQueryStatus fromString(String value) {
    return DatabaseQueryStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => DatabaseQueryStatus.error,
    );
  }
}

enum SlowQueryLevel {
  normal,
  slow,
  verySlow;

  static SlowQueryLevel fromString(String value) {
    return SlowQueryLevel.values.firstWhere(
      (l) => l.name == value,
      orElse: () => SlowQueryLevel.normal,
    );
  }
}

class DatabaseQueryEvent {
  const DatabaseQueryEvent({
    required this.eventId,
    required this.sessionId,
    required this.databaseId,
    required this.queryId,
    required this.operation,
    this.normalizedSql,
    this.tableNames = const [],
    required this.startedAt,
    required this.completedAt,
    required this.durationMs,
    required this.status,
    this.affectedRows,
    this.returnedRows,
    this.errorType,
    this.errorMessage,
    this.inTransaction = false,
    this.correlationId,
    required this.adapterName,
    required this.sdkVersion,
    required this.sequence,
    this.slowQueryLevel = SlowQueryLevel.normal,
  });

  final String eventId;
  final String sessionId;
  final String databaseId;
  final String queryId;
  final DatabaseQueryOperation operation;
  final String? normalizedSql;
  final List<String> tableNames;
  final DateTime startedAt;
  final DateTime completedAt;
  final int durationMs;
  final DatabaseQueryStatus status;
  final int? affectedRows;
  final int? returnedRows;
  final String? errorType;
  final String? errorMessage;
  final bool inTransaction;
  final String? correlationId;
  final String adapterName;
  final String sdkVersion;
  final int sequence;
  final SlowQueryLevel slowQueryLevel;

  factory DatabaseQueryEvent.fromJson(Map<String, dynamic> json) {
    return DatabaseQueryEvent(
      eventId: json['eventId'] as String,
      sessionId: json['sessionId'] as String,
      databaseId: json['databaseId'] as String,
      queryId: json['queryId'] as String,
      operation: DatabaseQueryOperation.fromString(
          json['operation'] as String? ?? 'other'),
      normalizedSql: json['normalizedSql'] as String?,
      tableNames:
          (json['tableNames'] as List<dynamic>?)?.cast<String>() ?? const [],
      startedAt: DateTime.parse(json['startedAt'] as String),
      completedAt: DateTime.parse(json['completedAt'] as String),
      durationMs: json['durationMs'] as int,
      status:
          DatabaseQueryStatus.fromString(json['status'] as String? ?? 'error'),
      affectedRows: json['affectedRows'] as int?,
      returnedRows: json['returnedRows'] as int?,
      errorType: json['errorType'] as String?,
      errorMessage: json['errorMessage'] as String?,
      inTransaction: json['inTransaction'] as bool? ?? false,
      correlationId: json['correlationId'] as String?,
      adapterName: json['adapterName'] as String? ?? '',
      sdkVersion: json['sdkVersion'] as String? ?? '',
      sequence: json['sequence'] as int? ?? 0,
      slowQueryLevel: SlowQueryLevel.fromString(
          json['slowQueryLevel'] as String? ?? 'normal'),
    );
  }

  Map<String, dynamic> toJson() => {
        'eventId': eventId,
        'sessionId': sessionId,
        'databaseId': databaseId,
        'queryId': queryId,
        'operation': operation.name,
        if (normalizedSql != null) 'normalizedSql': normalizedSql,
        'tableNames': tableNames,
        'startedAt': startedAt.toUtc().toIso8601String(),
        'completedAt': completedAt.toUtc().toIso8601String(),
        'durationMs': durationMs,
        'status': status.name,
        if (affectedRows != null) 'affectedRows': affectedRows,
        if (returnedRows != null) 'returnedRows': returnedRows,
        if (errorType != null) 'errorType': errorType,
        if (errorMessage != null) 'errorMessage': errorMessage,
        'inTransaction': inTransaction,
        if (correlationId != null) 'correlationId': correlationId,
        'adapterName': adapterName,
        'sdkVersion': sdkVersion,
        'sequence': sequence,
        'slowQueryLevel': slowQueryLevel.name,
      };
}
