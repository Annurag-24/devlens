import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../domain/performance_record.dart';

class FrameList extends StatelessWidget {
  const FrameList({super.key, required this.batches});

  final List<FrameBatchRecord> batches;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final recent = batches.take(20).toList();

    if (recent.isEmpty) {
      return Container(
        height: 60,
        decoration: BoxDecoration(
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Center(
          child: Text('No frame batches yet',
              style: TypographyTokens.bodySmall
                  .copyWith(color: colors.textTertiary)),
        ),
      );
    }

    return Column(
      children: recent.map((b) => _FrameBatchRow(batch: b)).toList(),
    );
  }
}

class _FrameBatchRow extends StatelessWidget {
  const _FrameBatchRow({required this.batch});
  final FrameBatchRecord batch;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final fps = batch.averageFps.toStringAsFixed(1);
    final jank = batch.jankyCount;
    final total = batch.frames.length;
    final ts = _formatTime(batch.batchTimestamp);

    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: SpacingTokens.md, vertical: SpacingTokens.sm),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text('$fps fps',
                style: TypographyTokens.labelSmall.copyWith(
                    color: double.tryParse(fps)! >= 55
                        ? const Color(0xFF22C55E)
                        : double.tryParse(fps)! >= 30
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFFEF4444))),
          ),
          const SizedBox(width: SpacingTokens.md),
          Expanded(
            child: Text('$total frames  •  $jank janky',
                style: TypographyTokens.bodySmall
                    .copyWith(color: colors.textSecondary)),
          ),
          Text(ts,
              style: TypographyTokens.labelSmall
                  .copyWith(color: colors.textTertiary)),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}
