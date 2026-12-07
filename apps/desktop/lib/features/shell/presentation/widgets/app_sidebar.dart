import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/color_tokens.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../../../core/navigation/app_routes.dart';
import 'sidebar_item.dart';

class AppSidebar extends ConsumerWidget {
  const AppSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final location = GoRouterState.of(context).uri.toString();

    return Container(
      width: SpacingTokens.sidebarWidth,
      color: colors.sidebar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SidebarHeader(),
          const SizedBox(height: SpacingTokens.sm),
          _SidebarSection(
            label: 'INSPECT',
            items: const [
              _SidebarItemData(
                icon: Icons.network_check_outlined,
                label: 'Network',
                route: AppRoutes.network,
              ),
              _SidebarItemData(
                icon: Icons.article_outlined,
                label: 'Logs',
                route: AppRoutes.logs,
              ),
              _SidebarItemData(
                icon: Icons.storage_outlined,
                label: 'Database',
                route: AppRoutes.database,
              ),
              _SidebarItemData(
                icon: Icons.speed_outlined,
                label: 'Performance',
                route: AppRoutes.performance,
              ),
              _SidebarItemData(
                icon: Icons.phone_android_outlined,
                label: 'Device',
                route: AppRoutes.device,
              ),
            ],
            currentLocation: location,
            onTap: (route) => context.go(route),
          ),
          const SizedBox(height: SpacingTokens.sm),
          _SidebarSection(
            label: 'SESSION',
            items: const [
              _SidebarItemData(
                icon: Icons.timeline_outlined,
                label: 'Timeline',
                route: AppRoutes.timeline,
              ),
              _SidebarItemData(
                icon: Icons.folder_outlined,
                label: 'Sessions',
                route: AppRoutes.sessions,
              ),
            ],
            currentLocation: location,
            onTap: (route) => context.go(route),
          ),
          const Spacer(),
          Divider(height: 1, color: colors.border),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: SpacingTokens.xs),
            child: SidebarItem(
              icon: Icons.settings_outlined,
              label: 'Settings',
              isActive: location == AppRoutes.settings,
              onTap: () => context.go(AppRoutes.settings),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Container(
      height: SpacingTokens.titleBarHeight,
      padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.lg),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: ColorTokens.accentPrimary,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: SpacingTokens.sm),
          Text(
            'DevLens',
            style: TypographyTokens.titleSmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarItemData {
  const _SidebarItemData({
    required this.icon,
    required this.label,
    required this.route,
  });
  final IconData icon;
  final String label;
  final String route;
}

class _SidebarSection extends StatelessWidget {
  const _SidebarSection({
    required this.label,
    required this.items,
    required this.currentLocation,
    required this.onTap,
  });

  final String label;
  final List<_SidebarItemData> items;
  final String currentLocation;
  final void Function(String route) onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            SpacingTokens.lg,
            SpacingTokens.sm,
            SpacingTokens.lg,
            SpacingTokens.xs,
          ),
          child: Text(
            label,
            style: TypographyTokens.labelSmall.copyWith(
              color: colors.textTertiary,
            ),
          ),
        ),
        ...items.map(
          (item) => SidebarItem(
            icon: item.icon,
            label: item.label,
            isActive: currentLocation == item.route,
            onTap: () => onTap(item.route),
          ),
        ),
      ],
    );
  }
}
