import 'network_record.dart';

abstract class NetworkRepository {
  Stream<List<NetworkRecord>> watchAll();
  Future<NetworkRecord?> getById(String requestId);
  Future<void> upsert(NetworkRecord record);
  Future<void> clear();
}
