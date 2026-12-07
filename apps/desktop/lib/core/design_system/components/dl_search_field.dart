import 'package:flutter/material.dart';
import '../../theme/tokens/color_tokens.dart';
import '../../theme/tokens/spacing_tokens.dart';
import '../../theme/tokens/typography_tokens.dart';
import '../../design_system/tokens/border_tokens.dart';
import '../../design_system/tokens/icon_tokens.dart';
import '../../theme/app_theme.dart';

class DlSearchField extends StatefulWidget {
  const DlSearchField({
    super.key,
    this.hint = 'Search…',
    this.onChanged,
    this.controller,
  });

  final String hint;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;

  @override
  State<DlSearchField> createState() => _DlSearchFieldState();
}

class _DlSearchFieldState extends State<DlSearchField> {
  late final TextEditingController _ctrl;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _ctrl = widget.controller ?? TextEditingController();
    _ctrl.addListener(() {
      final has = _ctrl.text.isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  void dispose() {
    if (widget.controller == null) _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return SizedBox(
      height: 28,
      child: TextField(
        controller: _ctrl,
        onChanged: widget.onChanged,
        style: TypographyTokens.bodyMedium.copyWith(color: colors.textPrimary),
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle:
              TypographyTokens.bodyMedium.copyWith(color: colors.textTertiary),
          prefixIcon: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.sm),
            child: Icon(Icons.search,
                size: IconTokens.sm, color: colors.textTertiary),
          ),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 32, minHeight: 28),
          suffixIcon: _hasText
              ? GestureDetector(
                  onTap: () {
                    _ctrl.clear();
                    widget.onChanged?.call('');
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: SpacingTokens.xs),
                    child: Icon(Icons.close,
                        size: IconTokens.sm, color: colors.textTertiary),
                  ),
                )
              : null,
          suffixIconConstraints:
              const BoxConstraints(minWidth: 28, minHeight: 28),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          filled: true,
          fillColor: colors.surface100,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(BorderTokens.radiusSm),
            borderSide: BorderSide(color: colors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(BorderTokens.radiusSm),
            borderSide: BorderSide(color: colors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(BorderTokens.radiusSm),
            borderSide: BorderSide(
                color: ColorTokens.accentPrimary, width: BorderTokens.thin),
          ),
          isDense: true,
        ),
      ),
    );
  }
}
