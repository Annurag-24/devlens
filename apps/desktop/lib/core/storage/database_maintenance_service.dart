import 'package:logging/logging.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'database/app_database.dart';

enum MaintenanceResult { ok, integrityError, error }

class DatabaseMaintenanceService {
  DatabaseMaintenanceService(
      {required AppDatabase database, required Logger log})
      : _db = database.db,
        _log = log;

  final Database _db;
  final Logger _log;

  Future<MaintenanceResult> runRoutineMaintenance() async {
    try {
      await _walCheckpoint();
      await _pragmaOptimize();
      return MaintenanceResult.ok;
    } catch (e) {
      _log.warning('Routine maintenance failed: $e');
      return MaintenanceResult.error;
    }
  }

  Future<MaintenanceResult> runIntegrityCheck() async {
    try {
      final result = await _db.rawQuery('PRAGMA integrity_check');
      final rows = result.map((r) => r.values.first.toString()).toList();

      if (rows.length == 1 && rows.first == 'ok') {
        _log.info('Database integrity check passed');
        return MaintenanceResult.ok;
      }

      _log.severe('Database integrity check failed: $rows');
      return MaintenanceResult.integrityError;
    } catch (e) {
      _log.severe('Integrity check threw: $e');
      return MaintenanceResult.error;
    }
  }

  Future<void> runVacuum() async {
    _log.info('Running VACUUM on DevLens database');
    await _db.rawQuery('VACUUM');
    _log.info('VACUUM complete');
  }

  Future<void> _walCheckpoint() async {
    await _db.rawQuery('PRAGMA wal_checkpoint(PASSIVE)');
  }

  Future<void> _pragmaOptimize() async {
    await _db.rawQuery('PRAGMA optimize');
  }
}
