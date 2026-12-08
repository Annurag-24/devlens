import 'package:flutter/material.dart';
import '../../theme/tokens/color_tokens.dart';
import '../../theme/tokens/typography_tokens.dart';
import '../../theme/app_theme.dart';

class DlTabBar extends StatelessWidget {
  const DlTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return SizedBox(
      height: 32,
      child: Row(
        children: [
          for (int i = 0; i < tabs.length; i++)
            _DlTab(
              label: tabs[i],
              isSelected: i == selectedIndex,
              onTap: () => onTabSelected(i),
              colors: colors,
            ),
        ],
      ),
    );
  }
}

class _DlTab extends StatefulWidget {
  const _DlTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.colors,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final DevLensColorExtension colors;

  @override
  State<_DlTab> createState() => _DlTabState();
}

class _DlTabState extends State<_DlTab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: widget.isSelected
                    ? ColorTokens.accentPrimary
                    : _hovered
                        ? widget.colors.border
                        : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Center(
            child: Text(
              widget.label,
              style: TypographyTokens.bodyMedium.copyWith(
                color: widget.isSelected
                    ? ColorTokens.accentPrimary
                    : widget.colors.textSecondary,
                fontWeight:
                    widget.isSelected ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
