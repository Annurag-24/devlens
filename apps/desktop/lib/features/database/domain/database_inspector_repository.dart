import 'package:devlens_protocol/devlens_protocol.dart';

import 'database_connection_record.dart';
import 'database_query_record.dart';

abstract class DatabaseInspectorRepository {
  Stream<List<DatabaseQueryRecord>> watchQueries(String sessionId);
  Stream<List<DatabaseQueryRecord>> watchSlowQueries(String sessionId);
  Stream<List<DatabaseConnectionRecord>> watchConnections(String sessionId);

  Future<List<DatabaseQueryRecord>> getQueriesByDatabase(
    String sessionId,
    String databaseId, {
    int limit = 500,
  });

  Future<DatabaseSchemaEvent?> getLatestSchema(
      String sessionId, String databaseId);
  Future<void> insertQuery(DatabaseQueryRecord record);
  Future<void> upsertConnection(DatabaseConnectionRecord record);
  Future<void> saveSchema(DatabaseSchemaEvent event, String deviceId);
  Future<void> clearSession(String sessionId);
}
