import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';

class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.subtitle,
  });

  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Container(
      padding: const EdgeInsets.all(SpacingTokens.lg),
      decoration: BoxDecoration(
        color: colors.surface100,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 14, color: colors.textTertiary),
            const SizedBox(width: SpacingTokens.xs),
            Text(label,
                style: TypographyTokens.labelSmall
                    .copyWith(color: colors.textTertiary)),
          ]),
          const SizedBox(height: SpacingTokens.sm),
          Text(
            unit.isNotEmpty ? '$value $unit' : value,
            style:
                TypographyTokens.titleLarge.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(subtitle,
              style: TypographyTokens.bodySmall
                  .copyWith(color: colors.textTertiary)),
        ],
      ),
    );
  }
}
