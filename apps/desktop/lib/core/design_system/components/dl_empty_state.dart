import 'package:flutter/material.dart';
import '../../theme/tokens/color_tokens.dart';
import '../../theme/tokens/spacing_tokens.dart';
import '../../theme/tokens/typography_tokens.dart';
import '../../theme/app_theme.dart';
import '../../design_system/tokens/icon_tokens.dart';

class DlEmptyState extends StatelessWidget {
  const DlEmptyState({
    super.key,
    required this.title,
    this.description,
    this.icon,
    this.action,
    this.compact = false,
  });

  final String title;
  final String? description;
  final IconData? icon;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    if (compact) {
      return Padding(
        padding: const EdgeInsets.all(SpacingTokens.lg),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: IconTokens.md, color: colors.textTertiary),
              const SizedBox(width: SpacingTokens.sm),
            ],
            Text(title,
                style: TypographyTokens.bodyMedium
                    .copyWith(color: colors.textTertiary)),
          ],
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: ColorTokens.accentPrimary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child:
                  Icon(icon, size: IconTokens.xl, color: colors.textTertiary),
            ),
            const SizedBox(height: SpacingTokens.lg),
          ],
          Text(
            title,
            style:
                TypographyTokens.titleSmall.copyWith(color: colors.textPrimary),
          ),
          if (description != null) ...[
            const SizedBox(height: SpacingTokens.xs),
            Text(
              description!,
              style: TypographyTokens.bodyMedium
                  .copyWith(color: colors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: SpacingTokens.lg),
            action!,
          ],
        ],
      ),
    );
  }
}
