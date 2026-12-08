import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class DeviceIdManager {
  DeviceIdManager({Logger? log}) : _log = log ?? Logger('DeviceIdManager');

  final Logger _log;
  static const String _fileName = '.devlens_device_id';

  String? _cachedId;

  Future<String> getOrCreateDeviceId() async {
    if (_cachedId != null) return _cachedId!;

    try {
      final dir = await getApplicationSupportDirectory();
      final file = File('${dir.path}/$_fileName');
      if (await file.exists()) {
        final id = (await file.readAsString()).trim();
        if (id.isNotEmpty) {
          _cachedId = id;
          return id;
        }
      }
      final newId = const Uuid().v4();
      await file.writeAsString(newId);
      _cachedId = newId;
      _log.fine('Created new device ID');
      return newId;
    } catch (e) {
      // Fallback to in-memory UUID if file system unavailable
      _log.warning('Could not persist device ID: $e — using ephemeral ID');
      _cachedId = const Uuid().v4();
      return _cachedId!;
    }
  }
}
