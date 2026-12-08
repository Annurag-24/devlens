import 'package:flutter/material.dart';
import '../../theme/tokens/color_tokens.dart';
import '../../theme/tokens/spacing_tokens.dart';
import '../../theme/tokens/typography_tokens.dart';
import '../../design_system/tokens/border_tokens.dart';
import '../../design_system/tokens/icon_tokens.dart';
import '../../theme/app_theme.dart';

class DlConnectionBanner extends StatelessWidget {
  const DlConnectionBanner({
    super.key,
    this.message = 'No device connected',
    this.detail =
        'Integrate the DevLens SDK into your app and launch it to begin inspection.',
  });

  final String message;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Container(
      padding: const EdgeInsets.all(SpacingTokens.md),
      decoration: BoxDecoration(
        color: ColorTokens.accentWarning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(BorderTokens.radiusMd),
        border: Border.all(
            color: ColorTokens.accentWarning.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline,
              size: IconTokens.md, color: ColorTokens.accentWarning),
          const SizedBox(width: SpacingTokens.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TypographyTokens.bodyMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: TypographyTokens.bodySmall
                      .copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
