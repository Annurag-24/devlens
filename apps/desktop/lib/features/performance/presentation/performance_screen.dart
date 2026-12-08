import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/dl_connection_banner.dart';
import '../../../core/layout/content_area.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/providers/storage_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../domain/performance_record.dart';
import 'widgets/fps_chart.dart';
import 'widgets/frame_list.dart';
import 'widgets/memory_chart.dart';
import 'widgets/metric_tile.dart';
import 'widgets/startup_view.dart';

class PerformanceScreen extends ConsumerWidget {
  const PerformanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frames = ref.watch(frameBatchesProvider).value ?? [];
    final memory = ref.watch(memoryRecordsProvider).value ?? [];
    final startup = ref.watch(startupRecordsProvider).value ?? [];

    final hasData = frames.isNotEmpty || memory.isNotEmpty;

    return DlWorkspaceLayout(
      title: 'Performance',
      description: 'Frame timing, memory usage, and startup metrics',
      child: DlContentArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!hasData) ...[
                const DlConnectionBanner(
                  message: 'No performance data yet',
                  detail:
                      'Connect a device and call DevLens.startPerformance() to begin collecting metrics.',
                ),
                const SizedBox(height: SpacingTokens.xl),
              ],
              _MetricRow(frames: frames, memory: memory),
              const SizedBox(height: SpacingTokens.xl),
              _SectionHeader(label: 'FPS over Time'),
              const SizedBox(height: SpacingTokens.sm),
              FpsChart(batches: frames),
              const SizedBox(height: SpacingTokens.xl),
              _SectionHeader(label: 'Memory Usage'),
              const SizedBox(height: SpacingTokens.sm),
              MemoryChart(records: memory),
              const SizedBox(height: SpacingTokens.xl),
              _SectionHeader(label: 'Recent Frames'),
              const SizedBox(height: SpacingTokens.sm),
              FrameList(batches: frames),
              const SizedBox(height: SpacingTokens.xl),
              _SectionHeader(label: 'Startup Timing'),
              const SizedBox(height: SpacingTokens.sm),
              StartupView(records: startup),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.frames, required this.memory});

  final List<FrameBatchRecord> frames;
  final List<MemoryRecord> memory;

  @override
  Widget build(BuildContext context) {
    final allFrames = frames.expand((b) => b.frames).toList();
    final totalFrames = allFrames.length;
    final jankyFrames = allFrames.where((f) => f.isJanky).length;
    final jankPct = totalFrames > 0
        ? (jankyFrames / totalFrames * 100).toStringAsFixed(1)
        : '—';

    final latestFps =
        frames.isNotEmpty ? frames.first.averageFps.toStringAsFixed(1) : '—';

    final latestMemMb =
        memory.isNotEmpty ? memory.first.rssMb.toStringAsFixed(1) : '—';

    return Row(
      children: [
        Expanded(
            child: MetricTile(
                label: 'FPS',
                value: latestFps,
                unit: 'fps',
                icon: Icons.speed_outlined,
                subtitle: 'Latest batch avg')),
        const SizedBox(width: SpacingTokens.md),
        Expanded(
            child: MetricTile(
                label: 'Memory',
                value: latestMemMb,
                unit: 'MB',
                icon: Icons.storage_outlined,
                subtitle: 'RSS (latest)')),
        const SizedBox(width: SpacingTokens.md),
        Expanded(
            child: MetricTile(
                label: 'Jank',
                value: jankPct,
                unit: totalFrames > 0 ? '%' : '',
                icon: Icons.warning_amber_outlined,
                subtitle: '$jankyFrames / $totalFrames frames')),
        const SizedBox(width: SpacingTokens.md),
        const Expanded(
            child: MetricTile(
                label: 'CPU',
                value: '—',
                unit: '',
                icon: Icons.memory,
                subtitle: 'Unavailable on Dart')),
      ],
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
