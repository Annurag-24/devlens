import 'dart:convert';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../storage/database/app_database.dart';
import 'custom_event_record.dart';

class CustomEventRepository {
  CustomEventRepository({required AppDatabase db, required Logger log})
      : _db = db,
        _log = log;

  final AppDatabase _db;
  final Logger _log;

  Future<void> insertEvent(CustomEvent event, String sessionId) async {
    try {
      await _db.db.insert(
        'custom_events',
        {
          'session_id': sessionId,
          'event_id': event.eventId,
          'event_name': event.eventName,
          'event_type': event.eventType,
          'category': event.category,
          'description': event.description,
          'attributes_json': jsonEncode(event.attributes),
          'correlation_id': event.correlationId,
          'sdk_version': event.sdkVersion,
          'timestamp': event.timestamp.millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    } catch (e) {
      _log.warning('Failed to insert custom event ${event.eventId}: $e');
    }
  }

  Future<List<CustomEventRecord>> getEvents({
    required String sessionId,
    String? eventType,
    int limit = 500,
  }) async {
    final rows = await _db.db.query(
      'custom_events',
      where: eventType != null
          ? 'session_id = ? AND event_type = ?'
          : 'session_id = ?',
      whereArgs: eventType != null ? [sessionId, eventType] : [sessionId],
      orderBy: 'timestamp ASC',
      limit: limit,
    );
    return rows.map(CustomEventRecord.fromMap).toList();
  }

  Future<void> deleteBySession(String sessionId) async {
    await _db.db.delete(
      'custom_events',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
  }
}
