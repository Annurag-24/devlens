import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';
import 'settings_service.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be provided via override');
});

final settingsServiceProvider = Provider<SettingsService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SettingsService(prefs);
});

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    return ref.watch(settingsServiceProvider).load();
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _update(state.copyWith(themeMode: mode));
  Future<void> setSidebarExpanded(bool v) =>
      _update(state.copyWith(sidebarExpanded: v));
  Future<void> setDefaultPort(int v) => _update(state.copyWith(defaultPort: v));
  Future<void> setAutoStartServer(bool v) =>
      _update(state.copyWith(autoStartServer: v));
  Future<void> setNetworkCaptureDefault(bool v) =>
      _update(state.copyWith(networkCaptureDefault: v));
  Future<void> setLogCaptureDefault(bool v) =>
      _update(state.copyWith(logCaptureDefault: v));
  Future<void> setPerformanceCaptureDefault(bool v) =>
      _update(state.copyWith(performanceCaptureDefault: v));
  Future<void> setDatabaseCaptureDefault(bool v) =>
      _update(state.copyWith(databaseCaptureDefault: v));
  Future<void> setMaxRetainedSessions(int v) =>
      _update(state.copyWith(maxRetainedSessions: v));
  Future<void> setMaxStorageMb(int v) =>
      _update(state.copyWith(maxStorageMb: v));
  Future<void> completeOnboarding() =>
      _update(state.copyWith(onboardingCompleted: true));
  Future<void> setSlowQueryThresholdMs(int v) =>
      _update(state.copyWith(slowQueryThresholdMs: v));

  Future<void> _update(AppSettings next) async {
    state = next;
    await ref.read(settingsServiceProvider).save(next);
  }
}
