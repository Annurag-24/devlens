import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:devlens_desktop/core/theme/app_theme.dart';
import 'package:devlens_desktop/features/network/presentation/network_screen.dart';

Widget _wrap(Widget child) => ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: Scaffold(body: child),
      ),
    );

void main() {
  testWidgets('NetworkScreen renders column headers', (tester) async {
    tester.view.physicalSize = const Size(2560, 1440);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const NetworkScreen()));
    await tester.pump();
    expect(find.text('METHOD'), findsOneWidget);
    expect(find.text('PATH'), findsOneWidget);
  });
}
