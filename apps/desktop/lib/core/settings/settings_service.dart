import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';

class SettingsService {
  SettingsService(this._prefs);

  final SharedPreferences _prefs;

  static const _keyThemeMode = 'settings.themeMode';
  static const _keySidebarExpanded = 'settings.sidebarExpanded';
  static const _keyDefaultPort = 'settings.defaultPort';
  static const _keyAutoStartServer = 'settings.autoStartServer';
  static const _keyNetworkCapture = 'settings.networkCaptureDefault';
  static const _keyLogCapture = 'settings.logCaptureDefault';
  static const _keyPerformanceCapture = 'settings.performanceCaptureDefault';
  static const _keyDatabaseCapture = 'settings.databaseCaptureDefault';
  static const _keyMaxRetainedSessions = 'settings.maxRetainedSessions';
  static const _keyMaxStorageMb = 'settings.maxStorageMb';
  static const _keyOnboardingCompleted = 'settings.onboardingCompleted';
  static const _keySlowQueryThresholdMs = 'settings.slowQueryThresholdMs';

  AppSettings load() {
    return AppSettings(
      themeMode: _loadThemeMode(),
      sidebarExpanded: _prefs.getBool(_keySidebarExpanded) ?? true,
      defaultPort: _prefs.getInt(_keyDefaultPort) ?? 8765,
      autoStartServer: _prefs.getBool(_keyAutoStartServer) ?? false,
      networkCaptureDefault: _prefs.getBool(_keyNetworkCapture) ?? true,
      logCaptureDefault: _prefs.getBool(_keyLogCapture) ?? true,
      performanceCaptureDefault: _prefs.getBool(_keyPerformanceCapture) ?? true,
      databaseCaptureDefault: _prefs.getBool(_keyDatabaseCapture) ?? true,
      maxRetainedSessions: _prefs.getInt(_keyMaxRetainedSessions) ?? 50,
      maxStorageMb: _prefs.getInt(_keyMaxStorageMb) ?? 500,
      onboardingCompleted: _prefs.getBool(_keyOnboardingCompleted) ?? false,
      slowQueryThresholdMs: _prefs.getInt(_keySlowQueryThresholdMs) ?? 100,
    );
  }

  Future<void> save(AppSettings settings) async {
    await Future.wait([
      _prefs.setString(_keyThemeMode, _encodeThemeMode(settings.themeMode)),
      _prefs.setBool(_keySidebarExpanded, settings.sidebarExpanded),
      _prefs.setInt(_keyDefaultPort, settings.defaultPort),
      _prefs.setBool(_keyAutoStartServer, settings.autoStartServer),
      _prefs.setBool(_keyNetworkCapture, settings.networkCaptureDefault),
      _prefs.setBool(_keyLogCapture, settings.logCaptureDefault),
      _prefs.setBool(
          _keyPerformanceCapture, settings.performanceCaptureDefault),
      _prefs.setBool(_keyDatabaseCapture, settings.databaseCaptureDefault),
      _prefs.setInt(_keyMaxRetainedSessions, settings.maxRetainedSessions),
      _prefs.setInt(_keyMaxStorageMb, settings.maxStorageMb),
      _prefs.setBool(_keyOnboardingCompleted, settings.onboardingCompleted),
      _prefs.setInt(_keySlowQueryThresholdMs, settings.slowQueryThresholdMs),
    ]);
  }

  ThemeMode _loadThemeMode() {
    final raw = _prefs.getString(_keyThemeMode);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  String _encodeThemeMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }
}
