import 'package:devlens_protocol/devlens_protocol.dart';

/// Abstract adapter for a monitored database.
/// Each adapter wraps one specific database connection and
/// routes operations through DevLens capture.
abstract class DatabaseAdapter {
  String get adapterName;
  String get databaseId;

  Future<void> close();

  Future<DatabaseSchemaEvent> collectSchema({
    required String sessionId,
    required String sdkVersion,
  });
}
