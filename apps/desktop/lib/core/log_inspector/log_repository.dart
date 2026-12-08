import 'dart:async';

import 'log_record.dart';

abstract class LogRepository {
  Stream<List<DevLensLogRecord>> watchAll();
  Future<void> insert(DevLensLogRecord record);
  Future<void> clear();
}

class InMemoryLogRepository implements LogRepository {
  final _records = <DevLensLogRecord>[];
  final _controller = StreamController<List<DevLensLogRecord>>.broadcast();

  @override
  Stream<List<DevLensLogRecord>> watchAll() async* {
    yield List.unmodifiable(_records);
    yield* _controller.stream;
  }

  @override
  Future<void> insert(DevLensLogRecord record) async {
    _records.add(record);
    _controller.add(List.unmodifiable(_records));
  }

  @override
  Future<void> clear() async {
    _records.clear();
    _controller.add([]);
  }

  void dispose() => _controller.close();
}
