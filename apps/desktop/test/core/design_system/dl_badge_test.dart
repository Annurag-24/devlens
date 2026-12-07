import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:devlens_desktop/core/design_system/components/dl_badge.dart';
import 'package:devlens_desktop/core/theme/app_theme.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    );

void main() {
  group('DlBadge', () {
    for (final variant in DlBadgeVariant.values) {
      testWidgets('renders $variant variant', (tester) async {
        await tester.pumpWidget(_wrap(
          DlBadge(label: variant.name.toUpperCase(), variant: variant),
        ));
        expect(find.text(variant.name.toUpperCase()), findsOneWidget);
      });
    }
  });

  group('DlMethodBadge', () {
    for (final method in ['GET', 'POST', 'PUT', 'DELETE']) {
      testWidgets('renders $method', (tester) async {
        await tester.pumpWidget(_wrap(DlMethodBadge(method: method)));
        expect(find.text(method), findsOneWidget);
      });
    }
  });

  group('DlStatusBadge', () {
    testWidgets('renders 200', (tester) async {
      await tester.pumpWidget(_wrap(const DlStatusBadge(status: 200)));
      expect(find.text('200'), findsOneWidget);
    });

    testWidgets('renders 500', (tester) async {
      await tester.pumpWidget(_wrap(const DlStatusBadge(status: 500)));
      expect(find.text('500'), findsOneWidget);
    });
  });
}
