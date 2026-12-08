import 'dart:async';
import 'dart:convert';

import 'package:devlens_protocol/devlens_protocol.dart';

import '../../../core/storage/database/app_database.dart';
import '../domain/performance_record.dart';
import 'performance_repository.dart';

class SqlitePerformanceRepository implements PerformanceRepository {
  SqlitePerformanceRepository(this._db);

  final AppDatabase _db;

  final _framesCtrl = StreamController<List<FrameBatchRecord>>.broadcast();
  final _memoryCtrl = StreamController<List<MemoryRecord>>.broadcast();
  final _startupCtrl = StreamController<List<StartupRecord>>.broadcast();

  @override
  Stream<List<FrameBatchRecord>> watchFrameBatches() async* {
    yield await _loadFrames();
    yield* _framesCtrl.stream;
  }

  @override
  Stream<List<MemoryRecord>> watchMemoryRecords() async* {
    yield await _loadMemory();
    yield* _memoryCtrl.stream;
  }

  @override
  Stream<List<StartupRecord>> watchStartupRecords() async* {
    yield await _loadStartup();
    yield* _startupCtrl.stream;
  }

  @override
  Future<void> insertFrameBatch(FrameBatchRecord record) async {
    await _db.db.insert('frame_metrics', {
      'session_id': record.sessionId,
      'device_id': record.deviceId,
      'batch_timestamp': record.batchTimestamp.millisecondsSinceEpoch,
      'target_frame_us': record.targetFrameUs,
      'frames_json': jsonEncode(record.frames.map((f) => f.toJson()).toList()),
    });
    _framesCtrl.add(await _loadFrames());
  }

  @override
  Future<void> insertMemoryRecord(MemoryRecord record) async {
    await _db.db.insert('memory_metrics', {
      'session_id': record.sessionId,
      'device_id': record.deviceId,
      'rss_bytes': record.rssBytes,
      'timestamp': record.timestamp.millisecondsSinceEpoch,
    });
    _memoryCtrl.add(await _loadMemory());
  }

  @override
  Future<void> insertStartupRecord(StartupRecord record) async {
    await _db.db.insert('startup_metrics', {
      'session_id': record.sessionId,
      'device_id': record.deviceId,
      'label': record.label,
      'duration_ms': record.durationMs,
      'timestamp': record.timestamp.millisecondsSinceEpoch,
    });
    _startupCtrl.add(await _loadStartup());
  }

  @override
  Future<void> clear() async {
    await _db.db.delete('frame_metrics');
    await _db.db.delete('memory_metrics');
    await _db.db.delete('startup_metrics');
    _framesCtrl.add([]);
    _memoryCtrl.add([]);
    _startupCtrl.add([]);
  }

  Future<List<FrameBatchRecord>> _loadFrames() async {
    final rows = await _db.db.query(
      'frame_metrics',
      orderBy: 'batch_timestamp DESC',
      limit: 500,
    );
    return rows.map(_rowToFrameBatch).toList();
  }

  Future<List<MemoryRecord>> _loadMemory() async {
    final rows = await _db.db.query(
      'memory_metrics',
      orderBy: 'timestamp DESC',
      limit: 1000,
    );
    return rows.map(_rowToMemory).toList();
  }

  Future<List<StartupRecord>> _loadStartup() async {
    final rows = await _db.db.query(
      'startup_metrics',
      orderBy: 'timestamp DESC',
    );
    return rows.map(_rowToStartup).toList();
  }

  FrameBatchRecord _rowToFrameBatch(Map<String, dynamic> row) {
    final framesJson = jsonDecode(row['frames_json'] as String) as List;
    return FrameBatchRecord(
      id: row['id'] as int,
      sessionId: row['session_id'] as String,
      deviceId: row['device_id'] as String,
      batchTimestamp:
          DateTime.fromMillisecondsSinceEpoch(row['batch_timestamp'] as int),
      targetFrameUs: row['target_frame_us'] as int,
      frames: framesJson
          .map((f) => FrameTimingData.fromJson(f as Map<String, dynamic>))
          .toList(),
    );
  }

  MemoryRecord _rowToMemory(Map<String, dynamic> row) {
    return MemoryRecord(
      id: row['id'] as int,
      sessionId: row['session_id'] as String,
      deviceId: row['device_id'] as String,
      rssBytes: row['rss_bytes'] as int,
      timestamp: DateTime.fromMillisecondsSinceEpoch(row['timestamp'] as int),
    );
  }

  StartupRecord _rowToStartup(Map<String, dynamic> row) {
    return StartupRecord(
      id: row['id'] as int,
      sessionId: row['session_id'] as String,
      deviceId: row['device_id'] as String,
      label: row['label'] as String,
      durationMs: row['duration_ms'] as int,
      timestamp: DateTime.fromMillisecondsSinceEpoch(row['timestamp'] as int),
    );
  }

  void dispose() {
    _framesCtrl.close();
    _memoryCtrl.close();
    _startupCtrl.close();
  }
}
