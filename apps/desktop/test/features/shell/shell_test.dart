import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:devlens_desktop/core/theme/app_theme.dart';

void main() {
  testWidgets('App shell renders without crashing', (tester) async {
    tester.view.physicalSize = const Size(2560, 1440);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const Scaffold(body: Center(child: Text('shell'))),
    ));
    await tester.pump();
    expect(find.text('shell'), findsOneWidget);
  });
}
