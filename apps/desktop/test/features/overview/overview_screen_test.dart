import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:devlens_desktop/core/theme/app_theme.dart';
import 'package:devlens_desktop/features/overview/presentation/overview_screen.dart';

Widget _wrap(Widget child) => ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: Scaffold(body: child),
      ),
    );

void main() {
  testWidgets('OverviewScreen renders stat tiles', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const OverviewScreen()));
    await tester.pump();
    expect(find.text('Connected Devices'), findsOneWidget);
    expect(find.text('Active Sessions'), findsOneWidget);
    expect(find.text('Events Today'), findsOneWidget);
  });

  testWidgets('OverviewScreen renders connection banner', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const OverviewScreen()));
    await tester.pump();
    expect(find.text('No device connected'), findsOneWidget);
  });
}
