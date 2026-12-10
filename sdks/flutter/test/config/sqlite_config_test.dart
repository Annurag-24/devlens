import 'package:devlens_flutter/src/devlens_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DevLensConfig SQLite placeholder fields', () {
    test('defaults: sqlitePersistence=false', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.sqlitePersistence, isFalse);
    });

    test('defaults: sqliteRetentionDays=7', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.sqliteRetentionDays, 7);
    });

    test('defaults: sqliteMaxRowsPerModule=50000', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.sqliteMaxRowsPerModule, 50000);
    });

    test('validate: sqliteRetentionDays <= 0 is error', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0', sqliteRetentionDays: 0);
      expect(c.validate(), anyElement(contains('sqliteRetentionDays')));
    });

    test('validate: sqliteMaxRowsPerModule <= 0 is error', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0', sqliteMaxRowsPerModule: 0);
      expect(c.validate(), anyElement(contains('sqliteMaxRowsPerModule')));
    });

    test('sqlitePersistence=true is stored but does not activate persistence', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        sqlitePersistence: true,
        sqliteRetentionDays: 30,
        sqliteMaxRowsPerModule: 100000,
      );
      // Field is stored
      expect(c.sqlitePersistence, isTrue);
      // Config is valid — no error for sqlitePersistence=true
      expect(c.validate(), isEmpty);
    });

    test('custom SQLite values pass validation', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        sqlitePersistence: true,
        sqliteRetentionDays: 30,
        sqliteMaxRowsPerModule: 100000,
      );
      expect(c.validate(), isEmpty);
    });
  });
}
