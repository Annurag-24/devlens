import 'package:flutter/material.dart';

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.sidebarExpanded = true,
    this.defaultPort = 8765,
    this.autoStartServer = false,
    this.networkCaptureDefault = true,
    this.logCaptureDefault = true,
    this.performanceCaptureDefault = true,
    this.databaseCaptureDefault = true,
    this.maxRetainedSessions = 50,
    this.maxStorageMb = 500,
    this.onboardingCompleted = false,
    this.slowQueryThresholdMs = 100,
  });

  final ThemeMode themeMode;
  final bool sidebarExpanded;
  final int defaultPort;
  final bool autoStartServer;
  final bool networkCaptureDefault;
  final bool logCaptureDefault;
  final bool performanceCaptureDefault;
  final bool databaseCaptureDefault;
  final int maxRetainedSessions;
  final int maxStorageMb;
  final bool onboardingCompleted;
  final int slowQueryThresholdMs;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? sidebarExpanded,
    int? defaultPort,
    bool? autoStartServer,
    bool? networkCaptureDefault,
    bool? logCaptureDefault,
    bool? performanceCaptureDefault,
    bool? databaseCaptureDefault,
    int? maxRetainedSessions,
    int? maxStorageMb,
    bool? onboardingCompleted,
    int? slowQueryThresholdMs,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      sidebarExpanded: sidebarExpanded ?? this.sidebarExpanded,
      defaultPort: defaultPort ?? this.defaultPort,
      autoStartServer: autoStartServer ?? this.autoStartServer,
      networkCaptureDefault:
          networkCaptureDefault ?? this.networkCaptureDefault,
      logCaptureDefault: logCaptureDefault ?? this.logCaptureDefault,
      performanceCaptureDefault:
          performanceCaptureDefault ?? this.performanceCaptureDefault,
      databaseCaptureDefault:
          databaseCaptureDefault ?? this.databaseCaptureDefault,
      maxRetainedSessions: maxRetainedSessions ?? this.maxRetainedSessions,
      maxStorageMb: maxStorageMb ?? this.maxStorageMb,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      slowQueryThresholdMs: slowQueryThresholdMs ?? this.slowQueryThresholdMs,
    );
  }
}
