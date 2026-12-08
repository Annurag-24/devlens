import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:devlens_desktop/core/settings/settings_service.dart';

void main() {
  group('SettingsService', () {
    late SettingsService svc;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      svc = SettingsService(prefs);
    });

    test('load returns defaults when nothing stored', () {
      final s = svc.load();
      expect(s.themeMode, ThemeMode.system);
      expect(s.defaultPort, 8765);
      expect(s.onboardingCompleted, false);
      expect(s.maxRetainedSessions, 50);
      expect(s.slowQueryThresholdMs, 100);
    });

    test('save then load round-trips all fields', () async {
      final original = svc.load().copyWith(
            themeMode: ThemeMode.dark,
            defaultPort: 9000,
            onboardingCompleted: true,
            maxRetainedSessions: 100,
            slowQueryThresholdMs: 500,
            autoStartServer: true,
            networkCaptureDefault: false,
          );

      await svc.save(original);
      final loaded = svc.load();

      expect(loaded.themeMode, ThemeMode.dark);
      expect(loaded.defaultPort, 9000);
      expect(loaded.onboardingCompleted, true);
      expect(loaded.maxRetainedSessions, 100);
      expect(loaded.slowQueryThresholdMs, 500);
      expect(loaded.autoStartServer, true);
      expect(loaded.networkCaptureDefault, false);
    });

    test('save then load preserves ThemeMode.light', () async {
      await svc.save(svc.load().copyWith(themeMode: ThemeMode.light));
      expect(svc.load().themeMode, ThemeMode.light);
    });

    test('save then load preserves ThemeMode.system', () async {
      await svc.save(svc.load().copyWith(themeMode: ThemeMode.system));
      expect(svc.load().themeMode, ThemeMode.system);
    });
  });
}
