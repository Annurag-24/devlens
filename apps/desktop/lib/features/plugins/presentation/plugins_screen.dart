import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/layout/content_area.dart';
import '../../../core/design_system/components/dl_badge.dart';
import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/design_system/components/dl_button.dart';
import '../../../core/theme/tokens/color_tokens.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/theme/app_theme.dart';

const _availablePlugins = [
  {
    'name': 'Redux Inspector',
    'description':
        'Visualise Redux/BLoC state changes alongside network events.',
    'version': '0.1.0',
    'category': 'State Management',
  },
  {
    'name': 'GraphQL Inspector',
    'description':
        'Parse and display GraphQL queries, mutations and subscriptions.',
    'version': '0.1.0',
    'category': 'Network',
  },
  {
    'name': 'Hive Inspector',
    'description': 'Browse and query Hive boxes directly from DevLens.',
    'version': '0.1.0',
    'category': 'Database',
  },
];

class PluginsScreen extends ConsumerWidget {
  const PluginsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DlWorkspaceLayout(
      title: 'Plugins',
      description: 'Extend DevLens with community and official plugins',
      child: DlContentArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(label: 'Installed'),
            const SizedBox(height: SpacingTokens.md),
            const DlEmptyState(
              icon: Icons.extension_outlined,
              title: 'No plugins installed',
              description: 'Install a plugin from the Available section below.',
              compact: true,
            ),
            const SizedBox(height: SpacingTokens.xl),
            _SectionHeader(label: 'Available'),
            const SizedBox(height: SpacingTokens.xs),
            const Text('Illustrative examples of planned plugins.'),
            const SizedBox(height: SpacingTokens.md),
            for (final p in _availablePlugins) ...[
              _PluginCard(plugin: p),
              const SizedBox(height: SpacingTokens.sm),
            ],
          ],
        ),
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

class _PluginCard extends StatelessWidget {
  const _PluginCard({required this.plugin});
  final Map<String, String> plugin;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Container(
      padding: const EdgeInsets.all(SpacingTokens.md),
      decoration: BoxDecoration(
        color: colors.surface100,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: ColorTokens.accentPrimary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.extension_outlined,
                size: 18, color: ColorTokens.accentPrimary),
          ),
          const SizedBox(width: SpacingTokens.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(plugin['name']!,
                      style: TypographyTokens.titleSmall
                          .copyWith(color: colors.textPrimary)),
                  const SizedBox(width: SpacingTokens.xs),
                  Text('v${plugin['version']}',
                      style: TypographyTokens.bodySmall
                          .copyWith(color: colors.textTertiary)),
                  const SizedBox(width: SpacingTokens.xs),
                  const DlBadge(
                      label: 'COMING SOON', variant: DlBadgeVariant.comingSoon),
                ]),
                const SizedBox(height: 2),
                Text(plugin['description']!,
                    style: TypographyTokens.bodySmall
                        .copyWith(color: colors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: SpacingTokens.sm),
          DlGhostButton(label: 'Details', onPressed: null),
        ],
      ),
    );
  }
}
