import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:logging/logging.dart';

import '../storage/database/app_database.dart';
import '../timeline/timeline_repository.dart';

class SessionExportResult {
  const SessionExportResult({this.filePath, this.error});
  final String? filePath;
  final String? error;
  bool get success => filePath != null;
}

class SessionExporter {
  SessionExporter({
    required AppDatabase db,
    required TimelineRepository timelineRepo,
    required Logger log,
  })  : _db = db,
        _timelineRepo = timelineRepo,
        _log = log;

  final AppDatabase _db;
  final TimelineRepository _timelineRepo;
  final Logger _log;

  Future<SessionExportResult> export(String sessionId) async {
    try {
      final document = await _buildDocument(sessionId);
      final jsonString = const JsonEncoder.withIndent('  ').convert(document);

      final location = await getSaveLocation(
        suggestedName: 'devlens-session-$sessionId.json',
        acceptedTypeGroups: const [
          XTypeGroup(label: 'JSON', extensions: ['json']),
        ],
      );

      if (location == null) {
        return const SessionExportResult(error: 'cancelled');
      }

      await File(location.path).writeAsString(jsonString, encoding: utf8);
      _log.info('Session exported to ${location.path}');
      return SessionExportResult(filePath: location.path);
    } catch (e) {
      _log.warning('Session export failed: $e');
      return SessionExportResult(error: e.toString());
    }
  }

  Future<Map<String, dynamic>> _buildDocument(String sessionId) async {
    final db = _db.db;

    final sessionRows = await db.query(
      'sessions',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
    final session =
        sessionRows.isNotEmpty ? sessionRows.first : <String, dynamic>{};

    final networkRows = await db.query(
      'network_records',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'request_timestamp ASC',
    );

    final logRows = await db.query(
      'logs',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp ASC',
    );

    final frameRows = await db.query(
      'frame_metrics',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'batch_timestamp ASC',
    );

    final memoryRows = await db.query(
      'memory_metrics',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp ASC',
    );

    final startupRows = await db.query(
      'startup_metrics',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp ASC',
    );

    final timelineEvents = await _timelineRepo.getEvents(
      sessionId: sessionId,
      limit: 10000,
    );

    final dbConnectionRows = await db.query(
      'db_connections',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'connected_at ASC',
    );

    final dbQueryRows = await db.query(
      'db_queries',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'started_at ASC',
    );

    final dbSchemaRows = await db.query(
      'db_schemas',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'captured_at ASC',
    );

    final customEventRows = await db.query(
      'custom_events',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp ASC',
    );

    return {
      'format': 'devlens-session',
      'formatVersion': 3,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'session': session,
      'network': networkRows,
      'logs': logRows,
      'performance': {
        'frameBatches': frameRows,
        'memorySamples': memoryRows,
        'startup': startupRows,
      },
      'database': {
        'connections': dbConnectionRows,
        'queries': dbQueryRows,
        'schemas': dbSchemaRows,
      },
      'timeline': timelineEvents.map((e) => e.toMap()).toList(),
      'customEvents': customEventRows,
      'exportMetadata': {
        'networkCount': networkRows.length,
        'logCount': logRows.length,
        'databaseQueryCount': dbQueryRows.length,
        'timelineCount': timelineEvents.length,
        'customEventCount': customEventRows.length,
        'exportedBy': 'DevLens v0.1.0',
      },
    };
  }
}
