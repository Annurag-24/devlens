import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../session/app_info.dart';
import '../../session/debug_session.dart';
import '../../session/device_info.dart';
import '../database/app_database.dart';
import 'session_repository.dart';

class SqliteSessionRepository implements SessionRepository {
  SqliteSessionRepository(this._appDb);

  final AppDatabase _appDb;
  Database get _db => _appDb.db;

  @override
  Future<void> upsertDevice(DeviceInfo device) async {
    await _db.insert(
      'devices',
      {
        'device_id': device.deviceId,
        'display_name': device.displayName,
        'platform': device.platform,
        'device_model': device.deviceModel,
        'os_version': device.osVersion,
        'first_seen': device.firstSeen.millisecondsSinceEpoch,
        'last_seen': device.lastSeen.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> upsertApp(AppInfo app) async {
    await _db.insert(
      'apps',
      {
        'app_id': app.appId,
        'app_name': app.appName,
        'app_version': app.appVersion,
        'platform': app.platform,
        'last_connected': app.lastConnected.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<String> createSession(DebugSession session) async {
    await _db.insert(
      'sessions',
      {
        'session_id': session.sessionId,
        'device_id': session.deviceInfo.deviceId,
        'app_id': session.appInfo.appId,
        'started_at': session.startedAt.millisecondsSinceEpoch,
        'ended_at': session.endedAt?.millisecondsSinceEpoch,
        'status': session.status.name,
        'sdk_version': session.sdkVersion,
        'protocol_version': session.protocolVersion,
        'client_id': session.clientId,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return session.sessionId;
  }

  @override
  Future<void> terminateSession(String sessionId, DateTime endedAt) async {
    await _db.update(
      'sessions',
      {
        'ended_at': endedAt.millisecondsSinceEpoch,
        'status': SessionStatus.terminated.name,
      },
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
  }

  @override
  Future<List<DebugSession>> getRecentSessions({int limit = 50}) async {
    final rows = await _db.rawQuery('''
      SELECT s.*,
             d.display_name, d.platform AS d_platform, d.device_model, d.os_version,
             d.first_seen, d.last_seen,
             a.app_name, a.app_version, a.platform AS a_platform, a.last_connected
      FROM sessions s
      JOIN devices d ON s.device_id = d.device_id
      JOIN apps a ON s.app_id = a.app_id
      ORDER BY s.started_at DESC
      LIMIT ?
    ''', [limit]);

    return rows.map(_rowToSession).toList();
  }

  @override
  Future<void> close() async {}

  DebugSession _rowToSession(Map<String, dynamic> row) {
    final device = DeviceInfo(
      deviceId: row['device_id'] as String,
      displayName: row['display_name'] as String,
      platform: row['d_platform'] as String,
      deviceModel: row['device_model'] as String,
      osVersion: row['os_version'] as String,
      firstSeen: DateTime.fromMillisecondsSinceEpoch(row['first_seen'] as int),
      lastSeen: DateTime.fromMillisecondsSinceEpoch(row['last_seen'] as int),
    );
    final app = AppInfo(
      appId: row['app_id'] as String,
      appName: row['app_name'] as String,
      appVersion: row['app_version'] as String,
      platform: row['a_platform'] as String,
      lastConnected:
          DateTime.fromMillisecondsSinceEpoch(row['last_connected'] as int),
    );
    return DebugSession(
      sessionId: row['session_id'] as String,
      deviceInfo: device,
      appInfo: app,
      startedAt: DateTime.fromMillisecondsSinceEpoch(row['started_at'] as int),
      endedAt: row['ended_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(row['ended_at'] as int)
          : null,
      status: SessionStatus.values.firstWhere(
        (s) => s.name == row['status'],
        orElse: () => SessionStatus.active,
      ),
      sdkVersion: row['sdk_version'] as String,
      protocolVersion: row['protocol_version'] as String,
      clientId: row['client_id'] as String?,
    );
  }
}
