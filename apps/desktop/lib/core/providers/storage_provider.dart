import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../database/database_event_processor.dart';
import '../storage/session_retention_service.dart';
import '../storage/database_maintenance_service.dart';
import '../device/device_event_processor.dart';
import '../export/session_exporter.dart';
import '../log_inspector/log_event_processor.dart';
import '../log_inspector/log_record.dart';
import '../log_inspector/log_repository.dart';
import '../log_inspector/sqlite_log_repository.dart';
import '../performance/performance_event_processor.dart';
import '../storage/database/app_database.dart';
import '../storage/repositories/session_repository.dart';
import '../storage/repositories/sqlite_session_repository.dart';
import '../timeline/sqlite_timeline_repository.dart';
import '../timeline/timeline_event.dart';
import '../timeline/timeline_processor.dart';
import '../timeline/timeline_repository.dart';
import '../../features/database/domain/database_connection_record.dart';
import '../../features/database/domain/database_inspector_repository.dart';
import '../../features/database/domain/database_query_record.dart';
import '../../features/database/domain/sqlite_database_inspector_repository.dart';
import '../../features/performance/data/performance_repository.dart';
import '../../features/performance/data/sqlite_performance_repository.dart';
import '../../features/performance/domain/performance_record.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('AppDatabase must be provided via override');
});

final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return SqliteSessionRepository(db);
});

final logRepositoryProvider = Provider<LogRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final repo = SqliteLogRepository(db);
  ref.onDispose(repo.dispose);
  return repo;
});

final logEventProcessorProvider = Provider<LogEventProcessor>((ref) {
  return LogEventProcessor(repository: ref.watch(logRepositoryProvider));
});

final logRecordsProvider = StreamProvider<List<DevLensLogRecord>>((ref) {
  return ref.watch(logRepositoryProvider).watchAll();
});

final selectedLogIdProvider = StateProvider<String?>((ref) => null);

final selectedLogProvider = Provider<DevLensLogRecord?>((ref) {
  final id = ref.watch(selectedLogIdProvider);
  if (id == null) return null;
  final logs = ref.watch(logRecordsProvider).value;
  if (logs == null) return null;
  try {
    return logs.firstWhere((r) => r.logId == id);
  } catch (_) {
    return null;
  }
});

final performanceRepositoryProvider = Provider<PerformanceRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final repo = SqlitePerformanceRepository(db);
  ref.onDispose(repo.dispose);
  return repo;
});

final performanceEventProcessorProvider =
    Provider<PerformanceEventProcessor>((ref) {
  return PerformanceEventProcessor(
      repository: ref.watch(performanceRepositoryProvider));
});

final frameBatchesProvider = StreamProvider<List<FrameBatchRecord>>((ref) {
  return ref.watch(performanceRepositoryProvider).watchFrameBatches();
});

final memoryRecordsProvider = StreamProvider<List<MemoryRecord>>((ref) {
  return ref.watch(performanceRepositoryProvider).watchMemoryRecords();
});

final startupRecordsProvider = StreamProvider<List<StartupRecord>>((ref) {
  return ref.watch(performanceRepositoryProvider).watchStartupRecords();
});

final timelineRepositoryProvider = Provider<TimelineRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final repo = SqliteTimelineRepository(db);
  ref.onDispose(repo.dispose);
  return repo;
});

final timelineProcessorProvider = Provider<TimelineProcessor>((ref) {
  return TimelineProcessor(repository: ref.watch(timelineRepositoryProvider));
});

final deviceEventProcessorProvider = Provider<DeviceEventProcessor>((ref) {
  final processor = DeviceEventProcessor(
    timelineProcessor: ref.watch(timelineProcessorProvider),
  );
  ref.onDispose(processor.dispose);
  return processor;
});

final databaseInspectorRepositoryProvider =
    Provider<DatabaseInspectorRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final repo = SqliteDatabaseInspectorRepository(db.db);
  ref.onDispose(repo.dispose);
  return repo;
});

final databaseEventProcessorProvider = Provider<DatabaseEventProcessor>((ref) {
  return DatabaseEventProcessor(
    repository: ref.watch(databaseInspectorRepositoryProvider),
    timelineProcessor: ref.watch(timelineProcessorProvider),
  );
});

final databaseQueriesProvider =
    StreamProvider.family<List<DatabaseQueryRecord>, String>((ref, sessionId) {
  return ref.watch(databaseInspectorRepositoryProvider).watchQueries(sessionId);
});

final databaseSlowQueriesProvider =
    StreamProvider.family<List<DatabaseQueryRecord>, String>((ref, sessionId) {
  return ref
      .watch(databaseInspectorRepositoryProvider)
      .watchSlowQueries(sessionId);
});

final databaseConnectionsProvider =
    StreamProvider.family<List<DatabaseConnectionRecord>, String>(
        (ref, sessionId) {
  return ref
      .watch(databaseInspectorRepositoryProvider)
      .watchConnections(sessionId);
});

final sessionExporterProvider = Provider<SessionExporter>((ref) {
  return SessionExporter(
    db: ref.watch(appDatabaseProvider),
    timelineRepo: ref.watch(timelineRepositoryProvider),
    log: Logger('SessionExporter'),
  );
});

final timelineEventsProvider =
    FutureProvider.family<List<TimelineEvent>, String>((ref, sessionId) async {
  return ref.watch(timelineRepositoryProvider).getEvents(
        sessionId: sessionId,
        limit: 500,
      );
});

final sessionRetentionServiceProvider =
    Provider<SessionRetentionService>((ref) {
  return SessionRetentionService(
    database: ref.watch(appDatabaseProvider),
    log: Logger('SessionRetentionService'),
  );
});

final databaseMaintenanceServiceProvider =
    Provider<DatabaseMaintenanceService>((ref) {
  return DatabaseMaintenanceService(
    database: ref.watch(appDatabaseProvider),
    log: Logger('DatabaseMaintenanceService'),
  );
});

final storageStatsProvider = FutureProvider<StorageStats>((ref) async {
  return ref.watch(sessionRetentionServiceProvider).getStats();
});
