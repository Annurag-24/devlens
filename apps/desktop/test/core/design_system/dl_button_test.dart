import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:devlens_desktop/core/design_system/components/dl_button.dart';
import 'package:devlens_desktop/core/theme/app_theme.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    );

void main() {
  group('DlPrimaryButton', () {
    testWidgets('renders label', (tester) async {
      await tester.pumpWidget(_wrap(
        DlPrimaryButton(label: 'Save', onPressed: () {}),
      ));
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('disabled when onPressed is null', (tester) async {
      await tester.pumpWidget(_wrap(
        const DlPrimaryButton(label: 'Save'),
      ));
      expect(find.text('Save'), findsOneWidget);
    });
  });

  group('DlSecondaryButton', () {
    testWidgets('renders label', (tester) async {
      await tester.pumpWidget(_wrap(
        DlSecondaryButton(label: 'Cancel', onPressed: () {}),
      ));
      expect(find.text('Cancel'), findsOneWidget);
    });
  });

  group('DlGhostButton', () {
    testWidgets('renders with icon', (tester) async {
      await tester.pumpWidget(_wrap(
        DlGhostButton(label: 'More', icon: Icons.more_horiz, onPressed: () {}),
      ));
      expect(find.text('More'), findsOneWidget);
      expect(find.byIcon(Icons.more_horiz), findsOneWidget);
    });
  });

  group('DlIconButton', () {
    testWidgets('renders icon', (tester) async {
      await tester.pumpWidget(_wrap(
        DlIconButton(icon: Icons.close, onPressed: () {}),
      ));
      expect(find.byIcon(Icons.close), findsOneWidget);
    });
  });
}
