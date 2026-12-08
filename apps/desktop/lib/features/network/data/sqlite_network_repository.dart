import 'dart:async';
import 'dart:convert';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../core/storage/database/app_database.dart';
import '../domain/network_record.dart';
import '../domain/network_repository.dart';

class SqliteNetworkRepository implements NetworkRepository {
  SqliteNetworkRepository(this._appDb);

  final AppDatabase _appDb;
  Database get _db => _appDb.db;

  final _controller = StreamController<List<NetworkRecord>>.broadcast();

  @override
  Stream<List<NetworkRecord>> watchAll() async* {
    yield await _fetchAll();
    yield* _controller.stream;
  }

  @override
  Future<NetworkRecord?> getById(String requestId) async {
    final rows = await _db.query(
      'network_records',
      where: 'request_id = ?',
      whereArgs: [requestId],
    );
    if (rows.isEmpty) return null;
    return _rowToRecord(rows.first);
  }

  @override
  Future<void> upsert(NetworkRecord record) async {
    await _db.insert(
      'network_records',
      _recordToRow(record),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _controller.add(await _fetchAll());
  }

  @override
  Future<void> clear() async {
    await _db.delete('network_records');
    _controller.add([]);
  }

  Future<List<NetworkRecord>> _fetchAll() async {
    final rows = await _db.query(
      'network_records',
      orderBy: 'request_timestamp DESC',
    );
    return rows.map(_rowToRecord).toList();
  }

  void dispose() => _controller.close();

  Map<String, dynamic> _recordToRow(NetworkRecord r) => {
        'request_id': r.requestId,
        'session_id': r.sessionId,
        'device_id': r.deviceId,
        'method': r.method,
        'url': r.url,
        'scheme': r.scheme,
        'host': r.host,
        'port': r.port,
        'path': r.path,
        'query_parameters': jsonEncode(r.queryParameters),
        'request_headers': jsonEncode(r.requestHeaders),
        'request_body': r.requestBody,
        'request_body_truncated': r.requestBodyTruncated ? 1 : 0,
        'request_body_size': r.requestBodySize,
        'request_timestamp': r.requestTimestamp.millisecondsSinceEpoch,
        'capture_adapter': r.captureAdapter,
        'sdk_version': r.sdkVersion,
        'platform': r.platform,
        'app_version': r.appVersion,
        'status': r.status.name,
        'status_code': r.statusCode,
        'response_headers':
            r.responseHeaders != null ? jsonEncode(r.responseHeaders) : null,
        'response_body': r.responseBody,
        'response_body_truncated': r.responseBodyTruncated ? 1 : 0,
        'response_body_size': r.responseBodySize,
        'response_timestamp': r.responseTimestamp?.millisecondsSinceEpoch,
        'duration_ms': r.durationMs,
        'failure_type': r.failureType?.name,
        'error_message': r.errorMessage,
      };

  NetworkRecord _rowToRecord(Map<String, dynamic> row) {
    return NetworkRecord(
      requestId: row['request_id'] as String,
      sessionId: row['session_id'] as String,
      deviceId: row['device_id'] as String,
      method: row['method'] as String,
      url: row['url'] as String,
      scheme: row['scheme'] as String,
      host: row['host'] as String,
      port: row['port'] as int,
      path: row['path'] as String,
      queryParameters: Map<String, String>.from(
          jsonDecode(row['query_parameters'] as String) as Map),
      requestHeaders: Map<String, String>.from(
          jsonDecode(row['request_headers'] as String) as Map),
      requestBody: row['request_body'] as String?,
      requestBodyTruncated: (row['request_body_truncated'] as int) == 1,
      requestBodySize: row['request_body_size'] as int?,
      requestTimestamp:
          DateTime.fromMillisecondsSinceEpoch(row['request_timestamp'] as int),
      captureAdapter: row['capture_adapter'] as String,
      sdkVersion: row['sdk_version'] as String,
      platform: row['platform'] as String,
      appVersion: row['app_version'] as String,
      status: NetworkRecordStatus.values.firstWhere(
        (s) => s.name == row['status'],
        orElse: () => NetworkRecordStatus.pending,
      ),
      statusCode: row['status_code'] as int?,
      responseHeaders: row['response_headers'] != null
          ? Map<String, String>.from(
              jsonDecode(row['response_headers'] as String) as Map)
          : null,
      responseBody: row['response_body'] as String?,
      responseBodyTruncated: (row['response_body_truncated'] as int) == 1,
      responseBodySize: row['response_body_size'] as int?,
      responseTimestamp: row['response_timestamp'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              row['response_timestamp'] as int)
          : null,
      durationMs: row['duration_ms'] as int?,
      failureType: row['failure_type'] != null
          ? NetworkFailureType.values.firstWhere(
              (t) => t.name == row['failure_type'],
              orElse: () => NetworkFailureType.unknown,
            )
          : null,
      errorMessage: row['error_message'] as String?,
    );
  }
}
