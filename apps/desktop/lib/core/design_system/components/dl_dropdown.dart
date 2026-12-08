import 'package:flutter/material.dart';
import '../../theme/tokens/spacing_tokens.dart';
import '../../theme/tokens/typography_tokens.dart';
import '../../design_system/tokens/border_tokens.dart';
import '../../theme/app_theme.dart';

class DlDropdownItem<T> {
  const DlDropdownItem({required this.label, required this.value});
  final String label;
  final T value;
}

class DlDropdown<T> extends StatelessWidget {
  const DlDropdown({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.hint,
  });

  final List<DlDropdownItem<T>> items;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    final selectedLabel =
        items.where((i) => i.value == value).map((i) => i.label).firstOrNull;

    return PopupMenuButton<T>(
      onSelected: onChanged,
      offset: const Offset(0, 32),
      itemBuilder: (_) => items
          .map(
            (item) => PopupMenuItem<T>(
              value: item.value,
              height: SpacingTokens.itemHeight,
              child: Text(
                item.label,
                style: TypographyTokens.bodyMedium.copyWith(
                  color: colors.textPrimary,
                  fontWeight:
                      item.value == value ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
          )
          .toList(),
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.sm),
        decoration: BoxDecoration(
          color: colors.surface100,
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(BorderTokens.radiusSm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              selectedLabel ?? hint ?? 'Select…',
              style: TypographyTokens.bodyMedium.copyWith(
                color: selectedLabel != null
                    ? colors.textPrimary
                    : colors.textTertiary,
              ),
            ),
            const SizedBox(width: SpacingTokens.xs),
            Icon(Icons.keyboard_arrow_down,
                size: 14, color: colors.textSecondary),
          ],
        ),
      ),
    );
  }
}
