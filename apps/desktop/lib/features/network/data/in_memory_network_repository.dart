import 'dart:async';

import '../domain/network_record.dart';
import '../domain/network_repository.dart';

class InMemoryNetworkRepository implements NetworkRepository {
  final _records = <String, NetworkRecord>{};
  final _controller = StreamController<List<NetworkRecord>>.broadcast();

  @override
  Stream<List<NetworkRecord>> watchAll() {
    return _controller.stream.map((_) => _orderedRecords());
  }

  @override
  Future<NetworkRecord?> getById(String requestId) async => _records[requestId];

  @override
  Future<void> upsert(NetworkRecord record) async {
    _records[record.requestId] = record;
    _controller.add(_orderedRecords());
  }

  @override
  Future<void> clear() async {
    _records.clear();
    _controller.add([]);
  }

  List<NetworkRecord> _orderedRecords() {
    final list = _records.values.toList()
      ..sort((a, b) => b.requestTimestamp.compareTo(a.requestTimestamp));
    return list;
  }

  void dispose() => _controller.close();
}
