import 'package:devlens_flutter_demo/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App renders without crashing', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: DemoApp()));
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
