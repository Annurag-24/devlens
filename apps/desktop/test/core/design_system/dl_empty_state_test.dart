import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:devlens_desktop/core/design_system/components/dl_empty_state.dart';
import 'package:devlens_desktop/core/theme/app_theme.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    );

void main() {
  group('DlEmptyState', () {
    testWidgets('renders title and description', (tester) async {
      await tester.pumpWidget(_wrap(
        const DlEmptyState(
          title: 'Nothing here',
          description: 'Add something to get started.',
          icon: Icons.inbox,
        ),
      ));
      expect(find.text('Nothing here'), findsOneWidget);
      expect(find.text('Add something to get started.'), findsOneWidget);
    });

    testWidgets('renders compact variant', (tester) async {
      await tester.pumpWidget(_wrap(
        const DlEmptyState(
          title: 'Empty',
          icon: Icons.inbox,
          compact: true,
        ),
      ));
      expect(find.text('Empty'), findsOneWidget);
    });

    testWidgets('renders action widget', (tester) async {
      await tester.pumpWidget(_wrap(
        DlEmptyState(
          title: 'Empty',
          action: ElevatedButton(onPressed: () {}, child: const Text('Do it')),
        ),
      ));
      expect(find.text('Do it'), findsOneWidget);
    });
  });
}
