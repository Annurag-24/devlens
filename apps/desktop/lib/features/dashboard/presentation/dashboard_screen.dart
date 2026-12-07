import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens/color_tokens.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/config/app_config.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: ColorTokens.accentPrimary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.search_rounded,
                color: ColorTokens.accentPrimary,
                size: 24,
              ),
            ),
            const SizedBox(height: SpacingTokens.lg),
            Text(
              'No device connected',
              style: TypographyTokens.titleMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: SpacingTokens.sm),
            Text(
              'Connect a device to start inspecting',
              style: TypographyTokens.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: SpacingTokens.xl),
            OutlinedButton(
              onPressed: () {},
              child: const Text('Connect Device'),
            ),
            const SizedBox(height: SpacingTokens.xl * 2),
            Text(
              '${AppConfig.appName} v${AppConfig.version}',
              style: TypographyTokens.labelSmall.copyWith(
                color: colors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
