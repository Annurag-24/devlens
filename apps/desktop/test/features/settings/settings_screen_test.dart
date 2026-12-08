import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:devlens_desktop/core/settings/settings_provider.dart';
import 'package:devlens_desktop/core/theme/app_theme.dart';
import 'package:devlens_desktop/features/settings/presentation/settings_screen.dart';

Future<Widget> _wrap() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const Scaffold(
        body: SizedBox(width: 1200, height: 800, child: SettingsScreen()),
      ),
    ),
  );
}

void main() {
  testWidgets('SettingsScreen renders section nav', (tester) async {
    tester.view.physicalSize = const Size(2560, 1440);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(await _wrap());
    await tester.pump();
    expect(find.text('General'), findsWidgets);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
  });
}
