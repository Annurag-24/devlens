import 'dart:async';

import '../domain/performance_record.dart';

abstract class PerformanceRepository {
  Stream<List<FrameBatchRecord>> watchFrameBatches();
  Stream<List<MemoryRecord>> watchMemoryRecords();
  Stream<List<StartupRecord>> watchStartupRecords();

  Future<void> insertFrameBatch(FrameBatchRecord record);
  Future<void> insertMemoryRecord(MemoryRecord record);
  Future<void> insertStartupRecord(StartupRecord record);
  Future<void> clear();
}

class InMemoryPerformanceRepository implements PerformanceRepository {
  final _frames = <FrameBatchRecord>[];
  final _memory = <MemoryRecord>[];
  final _startup = <StartupRecord>[];

  final _framesCtrl = StreamController<List<FrameBatchRecord>>.broadcast();
  final _memoryCtrl = StreamController<List<MemoryRecord>>.broadcast();
  final _startupCtrl = StreamController<List<StartupRecord>>.broadcast();

  @override
  Stream<List<FrameBatchRecord>> watchFrameBatches() async* {
    yield List.unmodifiable(_frames);
    yield* _framesCtrl.stream;
  }

  @override
  Stream<List<MemoryRecord>> watchMemoryRecords() async* {
    yield List.unmodifiable(_memory);
    yield* _memoryCtrl.stream;
  }

  @override
  Stream<List<StartupRecord>> watchStartupRecords() async* {
    yield List.unmodifiable(_startup);
    yield* _startupCtrl.stream;
  }

  @override
  Future<void> insertFrameBatch(FrameBatchRecord record) async {
    _frames.add(record);
    _framesCtrl.add(List.unmodifiable(_frames));
  }

  @override
  Future<void> insertMemoryRecord(MemoryRecord record) async {
    _memory.add(record);
    _memoryCtrl.add(List.unmodifiable(_memory));
  }

  @override
  Future<void> insertStartupRecord(StartupRecord record) async {
    _startup.add(record);
    _startupCtrl.add(List.unmodifiable(_startup));
  }

  @override
  Future<void> clear() async {
    _frames.clear();
    _memory.clear();
    _startup.clear();
    _framesCtrl.add([]);
    _memoryCtrl.add([]);
    _startupCtrl.add([]);
  }

  void dispose() {
    _framesCtrl.close();
    _memoryCtrl.close();
    _startupCtrl.close();
  }
}
