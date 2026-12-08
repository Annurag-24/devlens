import 'dart:convert';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:uuid/uuid.dart';

import '../log_inspector/log_record.dart';
import '../session/debug_session.dart';
import '../../features/database/domain/database_query_record.dart';
import '../../features/network/domain/network_record.dart';
import '../../features/performance/domain/performance_record.dart';
import 'timeline_event.dart';
import 'timeline_repository.dart';

class TimelineProcessor {
  TimelineProcessor({required TimelineRepository repository})
      : _repository = repository;

  final TimelineRepository _repository;
  final _uuid = const Uuid();

  Future<void> onNetworkRecord(NetworkRecord record) async {
    final isFailure = record.status == NetworkRecordStatus.failure;
    final severity =
        isFailure ? TimelineSeverityLevel.error : TimelineSeverityLevel.info;
    final title = '${record.method} ${record.host}${record.path}';
    final summary = isFailure
        ? 'Failed: ${record.errorMessage ?? record.failureType?.name ?? 'unknown'}'
        : '${record.statusCode ?? 'pending'} — ${record.durationMs != null ? '${record.durationMs}ms' : 'in flight'}';

    final event = TimelineEvent(
      id: _uuid.v4(),
      sessionId: record.sessionId,
      eventType: 'timeline.network.request',
      sourceModule: 'network',
      sourceEventId: record.requestId,
      correlationId: null,
      timestamp: record.requestTimestamp,
      title: title,
      summary: summary,
      severity: severity,
      metadataJson: jsonEncode({
        'method': record.method,
        'url': record.url,
        'statusCode': record.statusCode,
        'durationMs': record.durationMs,
      }),
    );
    await _repository.insertEvent(event);
  }

  Future<void> onLogRecord(DevLensLogRecord record) async {
    final severity = _logLevelToSeverity(record.level);
    final event = TimelineEvent(
      id: _uuid.v4(),
      sessionId: record.sessionId,
      eventType: 'timeline.log.entry',
      sourceModule: 'logs',
      sourceEventId: record.logId,
      correlationId: null,
      timestamp: record.timestamp,
      title: '[${record.level.name.toUpperCase()}] ${record.loggerName}',
      summary: record.message,
      severity: severity,
      metadataJson: jsonEncode({
        'level': record.level.name,
        'loggerName': record.loggerName,
        if (record.errorMessage != null) 'error': record.errorMessage,
      }),
    );
    await _repository.insertEvent(event);
  }

  Future<void> onFrameBatch(FrameBatchRecord batch) async {
    final fps = batch.averageFps.toStringAsFixed(1);
    final janky = batch.jankyCount;
    final severity =
        janky > 0 ? TimelineSeverityLevel.warning : TimelineSeverityLevel.debug;

    final event = TimelineEvent(
      id: _uuid.v4(),
      sessionId: batch.sessionId,
      eventType: 'timeline.performance.frame_batch',
      sourceModule: 'performance',
      sourceEventId: 'frame-${batch.batchTimestamp.millisecondsSinceEpoch}',
      correlationId: null,
      timestamp: batch.batchTimestamp,
      title: 'Frame batch — $fps FPS',
      summary: janky > 0 ? '$janky janky frames' : 'Smooth rendering',
      severity: severity,
      metadataJson: jsonEncode({
        'fps': batch.averageFps,
        'jankyCount': janky,
        'frameCount': batch.frames.length,
      }),
    );
    await _repository.insertEvent(event);
  }

  Future<void> onMemorySample(MemoryRecord record) async {
    final mb = (record.rssBytes / 1024 / 1024).toStringAsFixed(1);
    final event = TimelineEvent(
      id: _uuid.v4(),
      sessionId: record.sessionId,
      eventType: 'timeline.performance.memory',
      sourceModule: 'performance',
      sourceEventId: 'mem-${record.timestamp.millisecondsSinceEpoch}',
      correlationId: null,
      timestamp: record.timestamp,
      title: 'Memory: ${mb}MB RSS',
      summary: 'Process RSS snapshot',
      severity: TimelineSeverityLevel.debug,
      metadataJson: jsonEncode({'rssBytes': record.rssBytes}),
    );
    await _repository.insertEvent(event);
  }

  Future<void> onDeviceInfo(DeviceInfoEvent event, String sessionId) async {
    final te = TimelineEvent(
      id: _uuid.v4(),
      sessionId: sessionId,
      eventType: 'timeline.device.info',
      sourceModule: 'device',
      sourceEventId: event.eventId,
      correlationId: event.correlationId,
      timestamp: event.timestamp,
      title: 'Device info — ${event.model ?? event.platform ?? 'unknown'}',
      summary:
          '${event.appName} ${event.appVersion} on ${event.osVersion ?? event.platform ?? 'unknown'}',
      severity: TimelineSeverityLevel.info,
      metadataJson: jsonEncode({
        'platform': event.platform,
        'model': event.model,
        'osVersion': event.osVersion,
        'buildMode': event.buildMode,
      }),
    );
    await _repository.insertEvent(te);
  }

  Future<void> onSessionStart(DebugSession session) async {
    final event = TimelineEvent(
      id: _uuid.v4(),
      sessionId: session.sessionId,
      eventType: 'timeline.session.start',
      sourceModule: 'session',
      sourceEventId: session.sessionId,
      correlationId: null,
      timestamp: session.startedAt,
      title: 'Session started',
      summary:
          '${session.appInfo.appName} ${session.appInfo.appVersion} connected',
      severity: TimelineSeverityLevel.info,
      metadataJson: jsonEncode({
        'sessionId': session.sessionId,
        'sdkVersion': session.sdkVersion,
      }),
    );
    await _repository.insertEvent(event);
  }

  Future<void> onSessionEnd(DebugSession session) async {
    final ts = session.endedAt ?? DateTime.now().toUtc();
    final event = TimelineEvent(
      id: _uuid.v4(),
      sessionId: session.sessionId,
      eventType: 'timeline.session.end',
      sourceModule: 'session',
      sourceEventId: '${session.sessionId}-end',
      correlationId: null,
      timestamp: ts,
      title: 'Session ended',
      summary: 'Status: ${session.status.name}',
      severity: TimelineSeverityLevel.info,
      metadataJson: jsonEncode({'status': session.status.name}),
    );
    await _repository.insertEvent(event);
  }

  Future<void> onDatabaseQuery(DatabaseQueryRecord record) async {
    final isError = record.status == DatabaseQueryStatus.error;
    final isSlow = record.slowQueryLevel != SlowQueryLevel.normal;
    final severity = isError
        ? TimelineSeverityLevel.error
        : isSlow
            ? TimelineSeverityLevel.warning
            : TimelineSeverityLevel.debug;

    final opLabel = record.operation.name.toUpperCase();
    final tableLabel = record.tableNames.isNotEmpty
        ? record.tableNames.join(', ')
        : record.databaseId;
    final event = TimelineEvent(
      id: _uuid.v4(),
      sessionId: record.sessionId,
      eventType: 'timeline.database.query',
      sourceModule: 'database',
      sourceEventId: record.queryId,
      correlationId: record.correlationId,
      timestamp: record.startedAt,
      title: '$opLabel $tableLabel',
      summary: isError
          ? 'Error: ${record.errorMessage ?? record.errorType ?? 'unknown'}'
          : '${record.durationMs}ms${isSlow ? ' ⚠ slow' : ''}',
      severity: severity,
      metadataJson: jsonEncode({
        'operation': record.operation.name,
        'durationMs': record.durationMs,
        'databaseId': record.databaseId,
        'slowLevel': record.slowQueryLevel.name,
        if (isError) 'errorType': record.errorType,
      }),
    );
    await _repository.insertEvent(event);
  }

  Future<void> onCustomEvent(CustomEvent event, String sessionId) async {
    final isBreadcrumb = event.eventType == 'breadcrumb';
    final te = TimelineEvent(
      id: _uuid.v4(),
      sessionId: sessionId,
      eventType: 'timeline.custom.${event.eventType}',
      sourceModule: 'custom',
      sourceEventId: event.eventId,
      correlationId: event.correlationId,
      timestamp: event.timestamp,
      title: isBreadcrumb ? '[breadcrumb] ${event.eventName}' : event.eventName,
      summary: event.description ?? event.category ?? 'custom event',
      severity: TimelineSeverityLevel.info,
      metadataJson: jsonEncode({
        'eventType': event.eventType,
        if (event.category != null) 'category': event.category,
      }),
    );
    await _repository.insertEvent(te);
  }

  TimelineSeverityLevel _logLevelToSeverity(DevLensLogLevel level) {
    switch (level) {
      case DevLensLogLevel.verbose:
      case DevLensLogLevel.debug:
        return TimelineSeverityLevel.debug;
      case DevLensLogLevel.info:
        return TimelineSeverityLevel.info;
      case DevLensLogLevel.warning:
        return TimelineSeverityLevel.warning;
      case DevLensLogLevel.error:
      case DevLensLogLevel.fatal:
        return TimelineSeverityLevel.error;
    }
  }
}
