import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/layout/content_area.dart';
import '../../../core/design_system/components/dl_connection_banner.dart';
import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/providers/transport_provider.dart';
import '../../../core/theme/tokens/color_tokens.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/navigation/app_routes.dart';

class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DlWorkspaceLayout(
      title: 'Overview',
      description: 'Connected devices and recent activity',
      child: DlContentArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StatTileRow(),
            const SizedBox(height: SpacingTokens.xl),
            const DlConnectionBanner(),
            const SizedBox(height: SpacingTokens.xl),
            _SectionLabel(label: 'Recent Activity'),
            const SizedBox(height: SpacingTokens.sm),
            const DlEmptyState(
              icon: Icons.history,
              title: 'No recent activity',
              description:
                  'Events will appear here once a device is connected.',
              compact: false,
            ),
            const SizedBox(height: SpacingTokens.xl),
            _QuickLinks(),
          ],
        ),
      ),
    );
  }
}

class _StatTileRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deviceCount = ref.watch(connectedDeviceCountProvider);
    final activeSessions = ref.watch(activeSessionsProvider);
    final sessionCount = activeSessions.whenOrNull(data: (s) => s.length) ?? 0;

    return Row(
      children: [
        Expanded(
            child: _StatTile(
                label: 'Connected Devices',
                value: '$deviceCount',
                icon: Icons.devices)),
        const SizedBox(width: SpacingTokens.md),
        Expanded(
            child: _StatTile(
                label: 'Active Sessions',
                value: '$sessionCount',
                icon: Icons.play_circle_outline)),
        const SizedBox(width: SpacingTokens.md),
        const Expanded(
            child: _StatTile(
                label: 'Events Today', value: '0', icon: Icons.bolt_outlined)),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(
      {required this.label, required this.value, required this.icon});

  final String label;
  final String value;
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
      child: Row(
        children: [
          Icon(icon, size: 20, color: ColorTokens.accentPrimary),
          const SizedBox(width: SpacingTokens.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: TypographyTokens.titleLarge
                        .copyWith(color: colors.textPrimary)),
                Text(label,
                    style: TypographyTokens.bodySmall
                        .copyWith(color: colors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Text(label,
        style: TypographyTokens.titleSmall.copyWith(color: colors.textPrimary));
  }
}

class _QuickLinks extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(label: 'Quick Navigation'),
        const SizedBox(height: SpacingTokens.sm),
        Row(
          children: [
            _QuickLink(
                label: 'Devices',
                icon: Icons.devices,
                route: AppRoutes.devices),
            const SizedBox(width: SpacingTokens.sm),
            _QuickLink(
                label: 'Network',
                icon: Icons.network_check_outlined,
                route: AppRoutes.network),
            const SizedBox(width: SpacingTokens.sm),
            _QuickLink(
                label: 'Logs',
                icon: Icons.article_outlined,
                route: AppRoutes.logs),
          ],
        ),
      ],
    );
  }
}

class _QuickLink extends StatelessWidget {
  const _QuickLink(
      {required this.label, required this.icon, required this.route});
  final String label;
  final IconData icon;
  final String route;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return GestureDetector(
      onTap: () => context.go(route),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: SpacingTokens.md, vertical: SpacingTokens.sm),
        decoration: BoxDecoration(
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: ColorTokens.accentPrimary),
            const SizedBox(width: SpacingTokens.xs),
            Text(label,
                style: TypographyTokens.bodyMedium
                    .copyWith(color: colors.textPrimary)),
          ],
        ),
      ),
    );
  }
}
