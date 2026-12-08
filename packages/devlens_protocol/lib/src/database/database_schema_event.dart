class DatabaseColumnSchema {
  const DatabaseColumnSchema({
    required this.name,
    required this.declaredType,
    required this.isNullable,
    required this.isPrimaryKey,
    this.defaultValue,
  });

  final String name;
  final String declaredType;
  final bool isNullable;
  final bool isPrimaryKey;
  final String? defaultValue;

  factory DatabaseColumnSchema.fromJson(Map<String, dynamic> json) {
    return DatabaseColumnSchema(
      name: json['name'] as String,
      declaredType: json['declaredType'] as String? ?? '',
      isNullable: json['isNullable'] as bool? ?? true,
      isPrimaryKey: json['isPrimaryKey'] as bool? ?? false,
      defaultValue: json['defaultValue'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'declaredType': declaredType,
        'isNullable': isNullable,
        'isPrimaryKey': isPrimaryKey,
        if (defaultValue != null) 'defaultValue': defaultValue,
      };
}

class DatabaseIndexSchema {
  const DatabaseIndexSchema({
    required this.name,
    required this.isUnique,
    required this.columns,
  });

  final String name;
  final bool isUnique;
  final List<String> columns;

  factory DatabaseIndexSchema.fromJson(Map<String, dynamic> json) {
    return DatabaseIndexSchema(
      name: json['name'] as String,
      isUnique: json['isUnique'] as bool? ?? false,
      columns: (json['columns'] as List<dynamic>?)?.cast<String>() ?? const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'isUnique': isUnique,
        'columns': columns,
      };
}

class DatabaseTableSchema {
  const DatabaseTableSchema({
    required this.name,
    required this.columns,
    required this.indexes,
    this.foreignKeys = const [],
    this.isView = false,
    this.rowCount,
  });

  final String name;
  final List<DatabaseColumnSchema> columns;
  final List<DatabaseIndexSchema> indexes;
  final List<String> foreignKeys;
  final bool isView;
  final int? rowCount;

  factory DatabaseTableSchema.fromJson(Map<String, dynamic> json) {
    return DatabaseTableSchema(
      name: json['name'] as String,
      columns: (json['columns'] as List<dynamic>?)
              ?.map((c) =>
                  DatabaseColumnSchema.fromJson(c as Map<String, dynamic>))
              .toList() ??
          const [],
      indexes: (json['indexes'] as List<dynamic>?)
              ?.map((i) =>
                  DatabaseIndexSchema.fromJson(i as Map<String, dynamic>))
              .toList() ??
          const [],
      foreignKeys:
          (json['foreignKeys'] as List<dynamic>?)?.cast<String>() ?? const [],
      isView: json['isView'] as bool? ?? false,
      rowCount: json['rowCount'] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'columns': columns.map((c) => c.toJson()).toList(),
        'indexes': indexes.map((i) => i.toJson()).toList(),
        'foreignKeys': foreignKeys,
        'isView': isView,
        if (rowCount != null) 'rowCount': rowCount,
      };
}

class DatabaseSchemaEvent {
  const DatabaseSchemaEvent({
    required this.eventId,
    required this.sessionId,
    required this.databaseId,
    required this.capturedAt,
    this.schemaVersion,
    required this.tables,
    required this.sdkVersion,
    required this.sequence,
    this.correlationId,
  });

  final String eventId;
  final String sessionId;
  final String databaseId;
  final DateTime capturedAt;
  final int? schemaVersion;
  final List<DatabaseTableSchema> tables;
  final String sdkVersion;
  final int sequence;
  final String? correlationId;

  factory DatabaseSchemaEvent.fromJson(Map<String, dynamic> json) {
    return DatabaseSchemaEvent(
      eventId: json['eventId'] as String,
      sessionId: json['sessionId'] as String,
      databaseId: json['databaseId'] as String,
      capturedAt: DateTime.parse(json['capturedAt'] as String),
      schemaVersion: json['schemaVersion'] as int?,
      tables: (json['tables'] as List<dynamic>?)
              ?.map((t) =>
                  DatabaseTableSchema.fromJson(t as Map<String, dynamic>))
              .toList() ??
          const [],
      sdkVersion: json['sdkVersion'] as String? ?? '',
      sequence: json['sequence'] as int? ?? 0,
      correlationId: json['correlationId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'eventId': eventId,
        'sessionId': sessionId,
        'databaseId': databaseId,
        'capturedAt': capturedAt.toUtc().toIso8601String(),
        if (schemaVersion != null) 'schemaVersion': schemaVersion,
        'tables': tables.map((t) => t.toJson()).toList(),
        'sdkVersion': sdkVersion,
        'sequence': sequence,
        if (correlationId != null) 'correlationId': correlationId,
      };
}
