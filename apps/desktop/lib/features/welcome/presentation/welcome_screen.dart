import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/layout/workspace_layout.dart';
import '../../../core/design_system/components/dl_empty_state.dart';
import '../../../core/design_system/components/dl_button.dart';
import '../../../core/theme/tokens/color_tokens.dart';
import '../../../core/theme/tokens/spacing_tokens.dart';
import '../../../core/theme/tokens/typography_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/config/app_config.dart';
import '../../../core/navigation/app_routes.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DlWorkspaceLayout(
      title: 'Get Started',
      description: 'Connect your first mobile application',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(flex: 3, child: _SetupPanel()),
          _divider(context),
          const Expanded(flex: 2, child: _RecentSessionsPanel()),
        ],
      ),
    );
  }

  Widget _divider(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return VerticalDivider(width: 1, thickness: 1, color: colors.border);
  }
}

class _SetupPanel extends StatelessWidget {
  const _SetupPanel();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(SpacingTokens.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: ColorTokens.accentPrimary,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Icon(Icons.search_rounded,
                    color: Colors.white, size: 18),
              ),
              const SizedBox(width: SpacingTokens.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DevLens',
                      style: TypographyTokens.titleMedium
                          .copyWith(color: colors.textPrimary)),
                  Text('Mobile app inspection platform',
                      style: TypographyTokens.bodySmall
                          .copyWith(color: colors.textSecondary)),
                ],
              ),
            ],
          ),
          const SizedBox(height: SpacingTokens.xl),
          Text('Connect a platform',
              style: TypographyTokens.titleSmall
                  .copyWith(color: colors.textPrimary)),
          const SizedBox(height: SpacingTokens.md),
          const _PlatformCard(
            icon: Icons.flutter_dash,
            name: 'Flutter',
            description:
                'Add the devlens_flutter SDK to your pubspec.yaml and call DevLens.init().',
            color: Color(0xFF54C5F8),
          ),
          const SizedBox(height: SpacingTokens.sm),
          const _PlatformCard(
            icon: Icons.phone_iphone,
            name: 'iOS (Swift)',
            description:
                'Integrate the DevLens Swift SDK via Swift Package Manager.',
            color: Color(0xFF999999),
          ),
          const SizedBox(height: SpacingTokens.sm),
          const _PlatformCard(
            icon: Icons.android,
            name: 'Android (Kotlin)',
            description:
                'Add the DevLens Kotlin SDK dependency to your build.gradle.',
            color: Color(0xFF3DDC84),
          ),
          const SizedBox(height: SpacingTokens.xl),
          DlGhostButton(
            label: 'View Overview',
            icon: Icons.arrow_forward,
            onPressed: () => context.go(AppRoutes.overview),
          ),
          const SizedBox(height: SpacingTokens.xl),
          Text(
            '${AppConfig.appName} v${AppConfig.version}  •  Protocol ${AppConfig.protocolVersion}',
            style: TypographyTokens.labelSmall
                .copyWith(color: colors.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _PlatformCard extends StatelessWidget {
  const _PlatformCard({
    required this.icon,
    required this.name,
    required this.description,
    required this.color,
  });

  final IconData icon;
  final String name;
  final String description;
  final Color color;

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
          Icon(icon, size: 22, color: color),
          const SizedBox(width: SpacingTokens.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: TypographyTokens.titleSmall
                        .copyWith(color: colors.textPrimary)),
                const SizedBox(height: 2),
                Text(description,
                    style: TypographyTokens.bodySmall
                        .copyWith(color: colors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: SpacingTokens.sm),
          DlGhostButton(label: 'Setup Guide', onPressed: null),
        ],
      ),
    );
  }
}

class _RecentSessionsPanel extends StatelessWidget {
  const _RecentSessionsPanel();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Padding(
      padding: const EdgeInsets.all(SpacingTokens.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Recent Sessions',
              style: TypographyTokens.titleSmall
                  .copyWith(color: colors.textPrimary)),
          const SizedBox(height: SpacingTokens.lg),
          const Expanded(
            child: DlEmptyState(
              icon: Icons.folder_open_outlined,
              title: 'No sessions yet',
              description:
                  'Past sessions will appear here after your first connection.',
            ),
          ),
        ],
      ),
    );
  }
}
