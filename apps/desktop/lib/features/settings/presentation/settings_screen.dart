import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/config/app_config.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Padding(
        padding: const EdgeInsets.all(SpacingTokens.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Settings',
              style: TypographyTokens.titleLarge.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: SpacingTokens.xl),
            Text(
              'Version: ${AppConfig.version}',
              style: TypographyTokens.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            Text(
              'Protocol: ${AppConfig.protocolVersion}',
              style: TypographyTokens.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
