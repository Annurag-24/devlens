import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:devlens_desktop/core/providers/theme_provider.dart';
import 'package:devlens_desktop/core/settings/settings_provider.dart';

void main() {
  group('themeModeProvider', () {
    Future<ProviderContainer> makeContainer(
        {Map<String, Object> prefs = const {}}) async {
      SharedPreferences.setMockInitialValues(prefs);
      final sharedPrefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(sharedPrefs)],
      );
      return container;
    }

    test('defaults to ThemeMode.system when no preference stored', () async {
      final container = await makeContainer();
      addTearDown(container.dispose);
      expect(container.read(themeModeProvider), ThemeMode.system);
    });

    test('reads persisted ThemeMode.dark', () async {
      final container =
          await makeContainer(prefs: {'settings.themeMode': 'dark'});
      addTearDown(container.dispose);
      expect(container.read(themeModeProvider), ThemeMode.dark);
    });

    test('update persists through settings notifier', () async {
      final container = await makeContainer();
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.system);
      await container
          .read(settingsProvider.notifier)
          .setThemeMode(ThemeMode.light);
      expect(container.read(themeModeProvider), ThemeMode.light);
    });

    test('cycles system → light → dark via settings notifier', () async {
      final container = await makeContainer();
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.system);
      await container
          .read(settingsProvider.notifier)
          .setThemeMode(ThemeMode.light);
      expect(container.read(themeModeProvider), ThemeMode.light);
      await container
          .read(settingsProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      expect(container.read(themeModeProvider), ThemeMode.dark);
    });
  });
}
