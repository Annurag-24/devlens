import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/network/data/sqlite_network_repository.dart';
import '../../features/network/domain/network_record.dart';
import '../../features/network/domain/network_repository.dart';
import '../network/network_event_processor.dart';
import 'storage_provider.dart';

final networkRepositoryProvider = Provider<NetworkRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final repo = SqliteNetworkRepository(db);
  ref.onDispose(repo.dispose);
  return repo;
});

final networkEventProcessorProvider = Provider<NetworkEventProcessor>((ref) {
  return NetworkEventProcessor(
    repository: ref.watch(networkRepositoryProvider),
  );
});

final networkRecordsProvider = StreamProvider<List<NetworkRecord>>((ref) {
  return ref.watch(networkRepositoryProvider).watchAll();
});

final selectedNetworkRecordIdProvider = StateProvider<String?>((ref) => null);

final selectedNetworkRecordProvider = Provider<NetworkRecord?>((ref) {
  final id = ref.watch(selectedNetworkRecordIdProvider);
  if (id == null) return null;
  final records = ref.watch(networkRecordsProvider).value;
  if (records == null) return null;
  try {
    return records.firstWhere((r) => r.requestId == id);
  } catch (_) {
    return null;
  }
});

final networkSearchQueryProvider = StateProvider<String>((ref) => '');

final networkMethodFilterProvider =
    StateProvider<Set<String>>((ref) => const {});

final networkStatusFilterProvider =
    StateProvider<Set<NetworkRecordStatus>>((ref) => const {});

final filteredNetworkRecordsProvider =
    Provider<AsyncValue<List<NetworkRecord>>>((ref) {
  final records = ref.watch(networkRecordsProvider);
  final query = ref.watch(networkSearchQueryProvider).toLowerCase();
  final methods = ref.watch(networkMethodFilterProvider);
  final statuses = ref.watch(networkStatusFilterProvider);

  return records.whenData((all) {
    return all.where((r) {
      if (query.isNotEmpty &&
          !r.url.toLowerCase().contains(query) &&
          !r.host.toLowerCase().contains(query) &&
          !r.path.toLowerCase().contains(query)) {
        return false;
      }
      if (methods.isNotEmpty && !methods.contains(r.method)) return false;
      if (statuses.isNotEmpty && !statuses.contains(r.status)) return false;
      return true;
    }).toList();
  });
});
