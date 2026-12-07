import 'package:flutter/material.dart';
import '../../theme/tokens/spacing_tokens.dart';
import '../../theme/tokens/typography_tokens.dart';
import '../../theme/app_theme.dart';
import '../../design_system/tokens/border_tokens.dart';

class DlKbd extends StatelessWidget {
  const DlKbd({super.key, required this.keys});

  final List<String> keys;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: keys
          .map(
            (k) => Container(
              margin: const EdgeInsets.only(right: 2),
              padding: const EdgeInsets.symmetric(
                horizontal: SpacingTokens.xs,
                vertical: 1,
              ),
              decoration: BoxDecoration(
                color: colors.surface100,
                border: Border.all(color: colors.border),
                borderRadius: BorderRadius.circular(BorderTokens.radiusXs),
              ),
              child: Text(
                k,
                style: TypographyTokens.labelSmall.copyWith(
                  color: colors.textSecondary,
                  fontFamily: TypographyTokens.monoFontFamily,
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
