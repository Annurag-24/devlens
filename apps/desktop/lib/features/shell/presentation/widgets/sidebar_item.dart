import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/color_tokens.dart';
import '../../../../core/theme/tokens/spacing_tokens.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';

class SidebarItem extends StatelessWidget {
  const SidebarItem({
    super.key,
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: SpacingTokens.itemHeight,
        margin: const EdgeInsets.symmetric(
          horizontal: SpacingTokens.sm,
          vertical: 1,
        ),
        decoration: BoxDecoration(
          color: isActive ? colors.sidebarItemActive : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.sm),
        child: Row(
          children: [
            Icon(
              icon,
              size: 15,
              color:
                  isActive ? ColorTokens.accentPrimary : colors.textSecondary,
            ),
            const SizedBox(width: SpacingTokens.sm),
            Text(
              label,
              style: TypographyTokens.bodyMedium.copyWith(
                color: isActive ? colors.textPrimary : colors.textSecondary,
                fontWeight: isActive ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
