import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/design_system/components/dl_badge.dart';
import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/demo/demo_data.dart';
import '../../../core/providers/demo_data_provider.dart';
import '../../../core/theme/tokens/color_tokens.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/theme/app_theme.dart';

class TimelineScreen extends ConsumerStatefulWidget {
  const TimelineScreen({super.key});

  @override
  ConsumerState<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends ConsumerState<TimelineScreen> {
  final Set<String> _activeFilters = {
    'network',
    'log',
    'database',
    'performance',
    'user'
  };

  @override
  Widget build(BuildContext context) {
    final showDemo = ref.watch(showDemoDataProvider);

    final toolbar = _FilterBar(
      activeFilters: _activeFilters,
      onToggle: (type) => setState(() {
        if (_activeFilters.contains(type)) {
          _activeFilters.remove(type);
        } else {
          _activeFilters.add(type);
        }
      }),
    );

    final events = showDemo
        ? DemoData.timelineEvents
            .where((e) => _activeFilters.contains(e['type'] as String))
            .toList()
        : <Map<String, dynamic>>[];

    return DlWorkspaceLayout(
      title: 'Timeline',
      description: 'Correlated event stream across all modules',
      toolbar: toolbar,
      child: events.isEmpty
          ? DlEmptyState(
              icon: Icons.timeline_outlined,
              title: 'No events recorded',
              description: showDemo
                  ? 'No events match the active filters.'
                  : 'Connect a device to start a session and record events.',
            )
          : Column(
              children: [
                if (showDemo)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      SpacingTokens.xl,
                      SpacingTokens.sm,
                      SpacingTokens.xl,
                      0,
                    ),
                    child: Row(children: const [
                      DlBadge(label: 'DEMO DATA', variant: DlBadgeVariant.demo),
                    ]),
                  ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(SpacingTokens.xl),
                    itemCount: events.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: SpacingTokens.xs),
                    itemBuilder: (context, i) => _TimelineRow(event: events[i]),
                  ),
                ),
              ],
            ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.activeFilters, required this.onToggle});
  final Set<String> activeFilters;
  final ValueChanged<String> onToggle;

  static const _types = ['network', 'log', 'database', 'performance', 'user'];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Row(
      children: _types.map((t) {
        final active = activeFilters.contains(t);
        return GestureDetector(
          onTap: () => onToggle(t),
          child: Container(
            margin: const EdgeInsets.only(right: SpacingTokens.xs),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: active
                  ? ColorTokens.accentPrimary.withValues(alpha: 0.12)
                  : Colors.transparent,
              border: Border.all(
                color: active
                    ? ColorTokens.accentPrimary.withValues(alpha: 0.4)
                    : colors.border,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              t.toUpperCase(),
              style: TypographyTokens.labelSmall.copyWith(
                color: active ? ColorTokens.accentPrimary : colors.textTertiary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event});
  final Map<String, dynamic> event;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(
            event['time'] as String,
            style: TypographyTokens.bodyMediumMono
                .copyWith(color: colors.textTertiary),
          ),
        ),
        const SizedBox(width: SpacingTokens.sm),
        DlBadge(
            label: (event['type'] as String).toUpperCase(),
            variant: _variantFor(event['type'] as String)),
        const SizedBox(width: SpacingTokens.sm),
        Expanded(
          child: Text(
            event['description'] as String,
            style:
                TypographyTokens.bodyMedium.copyWith(color: colors.textPrimary),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  DlBadgeVariant _variantFor(String type) {
    switch (type) {
      case 'network':
        return DlBadgeVariant.info;
      case 'log':
        return DlBadgeVariant.neutral;
      case 'performance':
        return DlBadgeVariant.warning;
      default:
        return DlBadgeVariant.neutral;
    }
  }
}
