import 'package:logging/logging.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'database_adapter.dart';
import 'database_capture.dart';
import 'database_capture_config.dart';
import 'sqflite_database_adapter.dart';

/// Public API for DevLens database inspection.
///
/// Databases must be explicitly registered — DevLens never automatically
/// discovers or instruments arbitrary database connections.
class DevLensDatabase {
  static final Logger _log = Logger('DevLensDatabase');
  static final _uuid = const Uuid();
  static final _adapters = <String, DatabaseAdapter>{};

  /// Wraps a sqflite [Database] with DevLens instrumentation and registers it.
  ///
  /// Returns a [SqfliteDatabaseAdapter] that you use in place of the original
  /// [Database] for all instrumented operations. The original [Database] instance
  /// is used internally — do not use it directly after wrapping.
  static Future<SqfliteDatabaseAdapter> wrapSqflite({
    required Database database,
    required String name,
    String? databaseId,
    DatabaseCaptureConfig? config,
  }) async {
    final id = databaseId ?? _uuid.v4();
    final adapter = SqfliteDatabaseAdapter(database, databaseId: id, config: config);
    await _registerAdapter(adapter: adapter, name: name, config: config);
    return adapter;
  }

  /// Explicitly registers an already-created [DatabaseAdapter].
  static Future<void> register({
    required Database database,
    required String name,
    String? databaseId,
    DatabaseCaptureConfig? config,
  }) async {
    final id = databaseId ?? _uuid.v4();
    final adapter = SqfliteDatabaseAdapter(database, databaseId: id, config: config);
    await _registerAdapter(adapter: adapter, name: name, config: config);
  }

  /// Unregisters a database by its [databaseId].
  static Future<void> unregister(String databaseId) async {
    final adapter = _adapters.remove(databaseId);
    if (adapter == null) {
      _log.warning('DevLensDatabase.unregister: unknown databaseId $databaseId');
      return;
    }
    final capture = DatabaseCapture.instance;
    capture?.sendConnectionEvent(
      databaseId: databaseId,
      databaseName: databaseId,
      adapterName: adapter.adapterName,
      status: 'disconnected',
      sessionId: '',
    );
  }

  /// Sends an updated schema snapshot for the given database.
  static Future<void> refreshSchema(String databaseId) async {
    final adapter = _adapters[databaseId];
    if (adapter == null) {
      _log.warning('DevLensDatabase.refreshSchema: unknown databaseId $databaseId');
      return;
    }
    final capture = DatabaseCapture.instance;
    if (capture == null) {
      _log.warning('DevLensDatabase.refreshSchema: DevLens not initialized');
      return;
    }
    try {
      final schema = await adapter.collectSchema(sessionId: '', sdkVersion: '0.1.0');
      capture.sendSchemaEvent(schema);
    } catch (e) {
      _log.warning('Schema refresh failed for $databaseId: $e');
    }
  }

  static Future<void> _registerAdapter({
    required DatabaseAdapter adapter,
    required String name,
    DatabaseCaptureConfig? config,
  }) async {
    _adapters[adapter.databaseId] = adapter;

    final capture = DatabaseCapture.instance;
    if (capture == null) {
      _log.warning('DevLensDatabase: registered before DevLens.init — events will not be sent');
      return;
    }

    capture.sendConnectionEvent(
      databaseId: adapter.databaseId,
      databaseName: name,
      adapterName: adapter.adapterName,
      status: 'connected',
      sessionId: '',
    );

    if (config?.captureSchema ?? true) {
      try {
        final schema = await adapter.collectSchema(sessionId: '', sdkVersion: '0.1.0');
        capture.sendSchemaEvent(schema);
      } catch (e) {
        _log.warning('Initial schema capture failed for ${adapter.databaseId}: $e');
      }
    }
  }

  static void dispose() {
    _adapters.clear();
    DatabaseCapture.dispose();
  }
}
