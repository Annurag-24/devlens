import 'package:flutter/material.dart';
import '../../theme/tokens/spacing_tokens.dart';
import '../../theme/tokens/typography_tokens.dart';
import '../../theme/app_theme.dart';

class DlBreadcrumb extends StatelessWidget {
  const DlBreadcrumb({super.key, required this.segments});

  final List<String> segments;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final items = <Widget>[];

    for (int i = 0; i < segments.length; i++) {
      final isLast = i == segments.length - 1;
      items.add(
        Text(
          segments[i],
          style: TypographyTokens.bodySmall.copyWith(
            color: isLast ? colors.textPrimary : colors.textTertiary,
            fontWeight: isLast ? FontWeight.w500 : FontWeight.w400,
          ),
        ),
      );
      if (!isLast) {
        items.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.xs),
            child:
                Icon(Icons.chevron_right, size: 12, color: colors.textTertiary),
          ),
        );
      }
    }

    return Row(mainAxisSize: MainAxisSize.min, children: items);
  }
}
