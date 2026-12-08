import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../settings/settings_provider.dart';

final themeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(settingsProvider).themeMode;
});

final themeModeNotifierProvider = Provider<SettingsNotifier>((ref) {
  return ref.watch(settingsProvider.notifier);
});
