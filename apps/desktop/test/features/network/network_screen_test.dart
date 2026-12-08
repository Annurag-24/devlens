import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:devlens_desktop/core/settings/settings_provider.dart';
import 'package:devlens_desktop/core/providers/storage_provider.dart';
import 'package:devlens_desktop/core/storage/database/app_database.dart';
import 'package:devlens_desktop/core/theme/app_theme.dart';
import 'package:devlens_desktop/features/network/presentation/network_screen.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('NetworkScreen renders column headers', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // runAsync allows the sqflite isolate messages to be processed
    late AppDatabase db;
    await tester.runAsync(() async {
      db = await AppDatabase.openForTesting();
    });

    tester.view.physicalSize = const Size(2560, 1440);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    addTearDown(() => tester.runAsync(() async => db.close()));

    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appDatabaseProvider.overrideWithValue(db),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: const Scaffold(body: NetworkScreen()),
      ),
    ));
    await tester.pump();
    expect(find.text('METHOD'), findsOneWidget);
    expect(find.text('PATH'), findsOneWidget);
  });
}
