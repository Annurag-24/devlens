import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../domain/performance_record.dart';

class StartupView extends StatelessWidget {
  const StartupView({super.key, required this.records});

  final List<StartupRecord> records;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    if (records.isEmpty) {
      return Container(
        height: 60,
        decoration: BoxDecoration(
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Center(
          child: Text('No startup timing data',
              style: TypographyTokens.bodySmall
                  .copyWith(color: colors.textTertiary)),
        ),
      );
    }

    return Column(
      children: records.map((r) => _StartupRow(record: r)).toList(),
    );
  }
}

class _StartupRow extends StatelessWidget {
  const _StartupRow({required this.record});
  final StartupRecord record;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: SpacingTokens.md, vertical: SpacingTokens.sm),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(record.label,
                style: TypographyTokens.bodySmall
                    .copyWith(color: colors.textPrimary)),
          ),
          Text('${record.durationMs} ms',
              style: TypographyTokens.labelSmall.copyWith(
                  color: record.durationMs < 1000
                      ? const Color(0xFF22C55E)
                      : const Color(0xFFF59E0B),
                  fontFamily: 'JetBrains Mono')),
        ],
      ),
    );
  }
}
