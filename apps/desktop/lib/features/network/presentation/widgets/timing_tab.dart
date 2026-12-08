import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/color_tokens.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../domain/network_record.dart';

class TimingTab extends StatelessWidget {
  const TimingTab({super.key, required this.record});

  final NetworkRecord record;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(SpacingTokens.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row(colors, 'Request sent', _fmt(record.requestTimestamp)),
          if (record.responseTimestamp != null)
            _row(colors, 'Response received', _fmt(record.responseTimestamp!)),
          if (record.durationMs != null)
            _row(colors, 'Total duration', '${record.durationMs}ms'),
          if (record.durationMs != null) ...[
            const SizedBox(height: SpacingTokens.md),
            _DurationBar(durationMs: record.durationMs!),
          ],
        ],
      ),
    );
  }

  String _fmt(DateTime dt) => '${dt.hour.toString().padLeft(2, '0')}:'
      '${dt.minute.toString().padLeft(2, '0')}:'
      '${dt.second.toString().padLeft(2, '0')}.'
      '${dt.millisecond.toString().padLeft(3, '0')}';

  Widget _row(DevLensColorExtension colors, String key, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 160,
            child: Text(key,
                style: TypographyTokens.bodySmall
                    .copyWith(color: colors.textSecondary)),
          ),
          Text(value,
              style:
                  TypographyTokens.bodySmall.copyWith(fontFamily: 'monospace')),
        ],
      ),
    );
  }
}

class _DurationBar extends StatelessWidget {
  const _DurationBar({required this.durationMs});

  final int durationMs;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    final barColor = durationMs < 200
        ? ColorTokens.accentSuccess
        : durationMs < 1000
            ? ColorTokens.accentWarning
            : ColorTokens.accentDanger;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${durationMs}ms',
            style: TypographyTokens.labelSmall
                .copyWith(color: colors.textSecondary)),
        const SizedBox(height: 4),
        LayoutBuilder(builder: (context, constraints) {
          final barWidth =
              (durationMs / 2000).clamp(0.03, 1.0) * constraints.maxWidth;
          return Stack(
            children: [
              Container(
                height: 8,
                width: constraints.maxWidth,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Container(
                height: 8,
                width: barWidth,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}
