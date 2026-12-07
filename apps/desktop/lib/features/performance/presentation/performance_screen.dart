import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/layout/content_area.dart';
import '../../../core/design_system/components/dl_connection_banner.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/theme/app_theme.dart';

class PerformanceScreen extends ConsumerWidget {
  const PerformanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DlWorkspaceLayout(
      title: 'Performance',
      description: 'CPU, memory, FPS, and frame timing metrics',
      child: DlContentArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DlConnectionBanner(
              message: 'Performance monitoring inactive',
              detail:
                  'Connect a device to begin collecting CPU, memory and FPS metrics.',
            ),
            const SizedBox(height: SpacingTokens.xl),
            const _MetricTileRow(),
            const SizedBox(height: SpacingTokens.xl),
            _SectionHeader(label: 'Frame Timing'),
            const SizedBox(height: SpacingTokens.sm),
            const _EmptyChartArea(label: 'Frame timing chart — no data'),
            const SizedBox(height: SpacingTokens.xl),
            _SectionHeader(label: 'Startup Metrics'),
            const SizedBox(height: SpacingTokens.sm),
            const _EmptyChartArea(label: 'Startup metrics — no data'),
          ],
        ),
      ),
    );
  }
}

class _MetricTileRow extends StatelessWidget {
  const _MetricTileRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
            child: _MetricTile(
                label: 'CPU', value: '—', unit: '%', icon: Icons.memory)),
        SizedBox(width: SpacingTokens.md),
        Expanded(
            child: _MetricTile(
                label: 'Memory',
                value: '—',
                unit: 'MB',
                icon: Icons.storage_outlined)),
        SizedBox(width: SpacingTokens.md),
        Expanded(
            child: _MetricTile(
                label: 'FPS',
                value: '—',
                unit: '',
                icon: Icons.speed_outlined)),
        SizedBox(width: SpacingTokens.md),
        Expanded(
            child: _MetricTile(
                label: 'Uptime',
                value: '—',
                unit: '',
                icon: Icons.timer_outlined)),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
  });

  final String label;
  final String value;
  final String unit;
  final IconData icon;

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
          Text('Connect a device to monitor',
              style: TypographyTokens.bodySmall
                  .copyWith(color: colors.textTertiary)),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Text(label,
        style: TypographyTokens.titleSmall.copyWith(color: colors.textPrimary));
  }
}

class _EmptyChartArea extends StatelessWidget {
  const _EmptyChartArea({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Container(
      height: 120,
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Center(
        child: Text(label,
            style: TypographyTokens.bodySmall
                .copyWith(color: colors.textTertiary)),
      ),
    );
  }
}
