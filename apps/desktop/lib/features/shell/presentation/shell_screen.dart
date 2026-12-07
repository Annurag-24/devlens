import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'widgets/app_sidebar.dart';
import '../../../core/theme/app_theme.dart';

class ShellScreen extends ConsumerWidget {
  const ShellScreen({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Scaffold(
      body: Row(
        children: [
          const AppSidebar(),
          VerticalDivider(
            width: 1,
            thickness: 1,
            color: colors.border,
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
