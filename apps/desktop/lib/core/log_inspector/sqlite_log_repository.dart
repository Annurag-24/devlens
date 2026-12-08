import 'dart:async';
import 'dart:convert';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../storage/database/app_database.dart';
import 'log_record.dart';
import 'log_repository.dart';

class SqliteLogRepository implements LogRepository {
  SqliteLogRepository(this._appDb);

  final AppDatabase _appDb;
  Database get _db => _appDb.db;

  final _controller = StreamController<List<DevLensLogRecord>>.broadcast();

  @override
  Stream<List<DevLensLogRecord>> watchAll() async* {
    yield await _fetchAll();
    yield* _controller.stream;
  }

  @override
  Future<void> insert(DevLensLogRecord record) async {
    await _db.insert(
      'logs',
      {
        'log_id': record.logId,
        'session_id': record.sessionId,
        'device_id': record.deviceId,
        'level': record.level.name,
        'message': record.message,
        'logger_name': record.loggerName,
        'timestamp': record.timestamp.millisecondsSinceEpoch,
        'sequence_number': record.sequenceNumber,
        'error_message': record.errorMessage,
        'error_stack_trace': record.errorStackTrace,
        'extra': record.extra != null ? jsonEncode(record.extra) : null,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _controller.add(await _fetchAll());
  }

  @override
  Future<void> clear() async {
    await _db.delete('logs');
    _controller.add([]);
  }

  Future<List<DevLensLogRecord>> _fetchAll() async {
    final rows = await _db.query('logs', orderBy: 'timestamp DESC');
    return rows.map(_rowToRecord).toList();
  }

  void dispose() => _controller.close();

  DevLensLogRecord _rowToRecord(Map<String, dynamic> row) {
    return DevLensLogRecord(
      logId: row['log_id'] as String,
      sessionId: row['session_id'] as String,
      deviceId: row['device_id'] as String,
      level: DevLensLogLevel.values.firstWhere(
        (l) => l.name == row['level'],
        orElse: () => DevLensLogLevel.info,
      ),
      message: row['message'] as String,
      loggerName: row['logger_name'] as String,
      timestamp: DateTime.fromMillisecondsSinceEpoch(row['timestamp'] as int),
      sequenceNumber: row['sequence_number'] as int,
      errorMessage: row['error_message'] as String?,
      errorStackTrace: row['error_stack_trace'] as String?,
      extra: row['extra'] != null
          ? (jsonDecode(row['extra'] as String) as Map<String, dynamic>)
          : null,
    );
  }
}
