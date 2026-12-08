import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/color_tokens.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';

class BodyTab extends StatelessWidget {
  const BodyTab({
    super.key,
    required this.label,
    required this.body,
    required this.truncated,
    this.bodySize,
  });

  final String label;
  final String? body;
  final bool truncated;
  final int? bodySize;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    if (body == null) {
      return Padding(
        padding: const EdgeInsets.all(SpacingTokens.md),
        child: Text(
          'No $label body',
          style:
              TypographyTokens.bodySmall.copyWith(color: colors.textSecondary),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(SpacingTokens.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (truncated && bodySize != null)
            Padding(
              padding: const EdgeInsets.only(bottom: SpacingTokens.sm),
              child: Text(
                'Showing first ${_formatBytes(body!.length)} of ${_formatBytes(bodySize!)} (truncated)',
                style: TypographyTokens.labelSmall
                    .copyWith(color: ColorTokens.accentWarning),
              ),
            ),
          SelectableText(
            body!,
            style: TypographyTokens.bodySmall.copyWith(fontFamily: 'monospace'),
          ),
        ],
      ),
    );
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }
}
