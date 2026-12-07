import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:devlens_desktop/app.dart';

void main() {
  testWidgets('App renders without crashing', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(2560, 1440);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ProviderScope(child: DevLensApp()));
    await tester.pump();
    expect(find.byType(DevLensApp), findsOneWidget);
  });
}
