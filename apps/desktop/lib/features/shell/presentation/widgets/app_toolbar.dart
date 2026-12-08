import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/design_system/components/dl_status_dot.dart';
import '../../../../core/design_system/tokens/icon_tokens.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/settings/settings_provider.dart';

class AppToolbar extends ConsumerWidget {
  const AppToolbar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Container(
      height: SpacingTokens.titleBarHeight,
      decoration: BoxDecoration(
        color: colors.sidebar,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.md),
      child: Row(
        children: [
          _AppSelector(colors: colors),
          const SizedBox(width: SpacingTokens.md),
          _Divider(colors: colors),
          const SizedBox(width: SpacingTokens.md),
          _DeviceSelector(colors: colors),
          const SizedBox(width: SpacingTokens.md),
          _Divider(colors: colors),
          const SizedBox(width: SpacingTokens.md),
          const DlStatusDot(
              status: DlConnectionStatus.disconnected, showLabel: true),
          const Spacer(),
          _ToolbarAction(
            icon: Icons.search,
            tooltip: 'Global Search (⌘K)',
            onTap: null,
            colors: colors,
          ),
          const SizedBox(width: SpacingTokens.xs),
          _ThemeToggle(ref: ref, colors: colors),
          const SizedBox(width: SpacingTokens.xs),
          _ToolbarAction(
            icon: Icons.help_outline,
            tooltip: 'Documentation',
            onTap: null,
            colors: colors,
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider({required this.colors});
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
        height: 16, child: VerticalDivider(width: 1, color: colors.border));
  }
}

class _AppSelector extends StatelessWidget {
  const _AppSelector({required this.colors});
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.apps_outlined,
            size: IconTokens.sm, color: colors.textTertiary),
        const SizedBox(width: SpacingTokens.xs),
        Text(
          'No App Connected',
          style:
              TypographyTokens.bodyMedium.copyWith(color: colors.textTertiary),
        ),
        const SizedBox(width: SpacingTokens.xs),
        Icon(Icons.keyboard_arrow_down, size: 12, color: colors.textTertiary),
      ],
    );
  }
}

class _DeviceSelector extends StatelessWidget {
  const _DeviceSelector({required this.colors});
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.phone_android_outlined,
            size: IconTokens.sm, color: colors.textTertiary),
        const SizedBox(width: SpacingTokens.xs),
        Text(
          'No Device',
          style:
              TypographyTokens.bodyMedium.copyWith(color: colors.textTertiary),
        ),
        const SizedBox(width: SpacingTokens.xs),
        Icon(Icons.keyboard_arrow_down, size: 12, color: colors.textTertiary),
      ],
    );
  }
}

class _ToolbarAction extends StatefulWidget {
  const _ToolbarAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.colors,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final DevLensColorExtension colors;

  @override
  State<_ToolbarAction> createState() => _ToolbarActionState();
}

class _ToolbarActionState extends State<_ToolbarAction> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: _hovered
                  ? Colors.black.withValues(alpha: 0.06)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(widget.icon,
                size: IconTokens.sm, color: widget.colors.textSecondary),
          ),
        ),
      ),
    );
  }
}

class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle({required this.ref, required this.colors});
  final WidgetRef ref;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(themeModeProvider);
    final icon = switch (mode) {
      ThemeMode.light => Icons.light_mode_outlined,
      ThemeMode.dark => Icons.dark_mode_outlined,
      ThemeMode.system => Icons.brightness_auto_outlined,
    };
    return _ToolbarAction(
      icon: icon,
      tooltip: 'Toggle theme',
      colors: colors,
      onTap: () {
        final next = switch (mode) {
          ThemeMode.system => ThemeMode.light,
          ThemeMode.light => ThemeMode.dark,
          ThemeMode.dark => ThemeMode.system,
        };
        ref.read(settingsProvider.notifier).setThemeMode(next);
      },
    );
  }
}
