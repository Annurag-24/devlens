import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/color_tokens.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/design_system/components/dl_tooltip.dart';

final _sidebarCollapsedProvider = StateProvider<bool>((ref) => false);

class AppSidebar extends ConsumerWidget {
  const AppSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collapsed = ref.watch(_sidebarCollapsedProvider);
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final location = GoRouterState.of(context).uri.toString();
    final width = collapsed
        ? SpacingTokens.sidebarCollapsedWidth
        : SpacingTokens.sidebarWidth;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeInOut,
      width: width,
      color: colors.sidebar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SidebarHeader(collapsed: collapsed),
          const SizedBox(height: SpacingTokens.xs),
          _navItem(context, ref, collapsed, location,
              icon: Icons.home_outlined,
              label: 'Overview',
              route: AppRoutes.overview),
          const SizedBox(height: 2),
          _navItem(context, ref, collapsed, location,
              icon: Icons.devices_outlined,
              label: 'Devices',
              route: AppRoutes.devices),
          _sectionLabel(colors, collapsed, 'INSPECT'),
          _navItem(context, ref, collapsed, location,
              icon: Icons.network_check_outlined,
              label: 'Network',
              route: AppRoutes.network),
          _navItem(context, ref, collapsed, location,
              icon: Icons.article_outlined,
              label: 'Logs',
              route: AppRoutes.logs),
          _navItem(context, ref, collapsed, location,
              icon: Icons.storage_outlined,
              label: 'Database',
              route: AppRoutes.database),
          _navItem(context, ref, collapsed, location,
              icon: Icons.speed_outlined,
              label: 'Performance',
              route: AppRoutes.performance),
          _navItem(context, ref, collapsed, location,
              icon: Icons.search_outlined,
              label: 'Search',
              route: AppRoutes.search),
          _sectionLabel(colors, collapsed, 'SESSION'),
          _navItem(context, ref, collapsed, location,
              icon: Icons.timeline_outlined,
              label: 'Timeline',
              route: AppRoutes.timeline),
          _navItem(context, ref, collapsed, location,
              icon: Icons.folder_outlined,
              label: 'Sessions',
              route: AppRoutes.sessions),
          _navItem(context, ref, collapsed, location,
              icon: Icons.extension_outlined,
              label: 'Plugins',
              route: AppRoutes.plugins),
          const Spacer(),
          Divider(height: 1, color: colors.border),
          _CollapseToggle(collapsed: collapsed, colors: colors),
          Divider(height: 1, color: colors.border),
          _navItem(context, ref, collapsed, location,
              icon: Icons.settings_outlined,
              label: 'Settings',
              route: AppRoutes.settings),
          const SizedBox(height: SpacingTokens.xs),
        ],
      ),
    );
  }

  Widget _sectionLabel(
      DevLensColorExtension colors, bool collapsed, String label) {
    if (collapsed) return const SizedBox(height: SpacingTokens.sm);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SpacingTokens.lg,
        SpacingTokens.sm,
        SpacingTokens.lg,
        SpacingTokens.xs,
      ),
      child: Text(
        label,
        style: TypographyTokens.labelSmall.copyWith(color: colors.textTertiary),
      ),
    );
  }

  Widget _navItem(
    BuildContext context,
    WidgetRef ref,
    bool collapsed,
    String location, {
    required IconData icon,
    required String label,
    required String route,
  }) {
    final isActive = location == route;
    final item = _SidebarNavItem(
      icon: icon,
      label: label,
      route: route,
      isActive: isActive,
      collapsed: collapsed,
      onTap: () => context.go(route),
    );
    return item;
  }
}

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader({required this.collapsed});
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return SizedBox(
      height: SpacingTokens.titleBarHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.sm),
        child: Row(
          children: [
            const SizedBox(width: 4),
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: ColorTokens.accentPrimary,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            if (!collapsed) ...[
              const SizedBox(width: SpacingTokens.sm),
              Text(
                'DevLens',
                style: TypographyTokens.titleSmall
                    .copyWith(color: colors.textPrimary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.route,
    required this.isActive,
    required this.collapsed,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String route;
  final bool isActive;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final item = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          height: SpacingTokens.itemHeight,
          margin: const EdgeInsets.symmetric(
              horizontal: SpacingTokens.xs, vertical: 1),
          padding: EdgeInsets.symmetric(
            horizontal: widget.collapsed ? 0 : SpacingTokens.sm,
          ),
          decoration: BoxDecoration(
            color: widget.isActive
                ? colors.sidebarItemActive
                : _hovered
                    ? Colors.black.withValues(alpha: 0.04)
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            boxShadow: widget.isActive
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: widget.collapsed
              ? Center(
                  child: Icon(
                    widget.icon,
                    size: 16,
                    color: widget.isActive
                        ? ColorTokens.accentPrimary
                        : colors.textSecondary,
                  ),
                )
              : Row(children: [
                  Icon(
                    widget.icon,
                    size: 15,
                    color: widget.isActive
                        ? ColorTokens.accentPrimary
                        : colors.textSecondary,
                  ),
                  const SizedBox(width: SpacingTokens.sm),
                  Text(
                    widget.label,
                    style: TypographyTokens.bodyMedium.copyWith(
                      color: widget.isActive
                          ? colors.textPrimary
                          : colors.textSecondary,
                      fontWeight:
                          widget.isActive ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                ]),
        ),
      ),
    );

    if (widget.collapsed) {
      return DlTooltip(message: widget.label, child: item);
    }
    return item;
  }
}

class _CollapseToggle extends StatelessWidget {
  const _CollapseToggle({required this.collapsed, required this.colors});
  final bool collapsed;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) => GestureDetector(
        onTap: () =>
            ref.read(_sidebarCollapsedProvider.notifier).state = !collapsed,
        child: SizedBox(
          height: 28,
          child: Row(
            mainAxisAlignment:
                collapsed ? MainAxisAlignment.center : MainAxisAlignment.end,
            children: [
              Padding(
                padding:
                    EdgeInsets.only(right: collapsed ? 0 : SpacingTokens.sm),
                child: Icon(
                  collapsed ? Icons.chevron_right : Icons.chevron_left,
                  size: 14,
                  color: colors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
