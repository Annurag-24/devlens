import 'package:flutter/material.dart';
import '../../theme/tokens/color_tokens.dart';
import '../../theme/tokens/spacing_tokens.dart';
import '../../theme/tokens/typography_tokens.dart';
import '../../design_system/tokens/border_tokens.dart';
import '../../design_system/tokens/icon_tokens.dart';

enum _ButtonVariant { primary, secondary, ghost, danger }

class DlPrimaryButton extends StatelessWidget {
  const DlPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => _DlButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      variant: _ButtonVariant.primary);
}

class DlSecondaryButton extends StatelessWidget {
  const DlSecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => _DlButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      variant: _ButtonVariant.secondary);
}

class DlGhostButton extends StatelessWidget {
  const DlGhostButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => _DlButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      variant: _ButtonVariant.ghost);
}

class DlDangerButton extends StatelessWidget {
  const DlDangerButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => _DlButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      variant: _ButtonVariant.danger);
}

class DlIconButton extends StatefulWidget {
  const DlIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
  });
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  State<DlIconButton> createState() => _DlIconButtonState();
}

class _DlIconButtonState extends State<DlIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDisabled = widget.onPressed == null;
    return Tooltip(
      message: widget.tooltip ?? '',
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: _hovered && !isDisabled
                  ? Colors.black.withValues(alpha: 0.06)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(BorderTokens.radiusSm),
            ),
            child: Icon(
              widget.icon,
              size: IconTokens.md,
              color: isDisabled
                  ? ColorTokens.textTertiaryLight
                  : ColorTokens.accentPrimary.withValues(alpha: 0.8),
            ),
          ),
        ),
      ),
    );
  }
}

class _DlButton extends StatefulWidget {
  const _DlButton({
    required this.label,
    required this.variant,
    this.onPressed,
    this.icon,
  });
  final String label;
  final _ButtonVariant variant;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  State<_DlButton> createState() => _DlButtonState();
}

class _DlButtonState extends State<_DlButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDisabled = widget.onPressed == null;
    final bg = _bg(isDisabled);
    final fg = _fg(isDisabled);
    final border = _border();

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: SpacingTokens.sm),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(BorderTokens.radiusSm),
            border: border,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: IconTokens.sm, color: fg),
                const SizedBox(width: SpacingTokens.xs),
              ],
              Text(
                widget.label,
                style: TypographyTokens.bodyMedium.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _bg(bool disabled) {
    if (disabled) return Colors.black.withValues(alpha: 0.04);
    switch (widget.variant) {
      case _ButtonVariant.primary:
        return _hovered
            ? ColorTokens.accentPrimaryHover
            : ColorTokens.accentPrimary;
      case _ButtonVariant.danger:
        return _hovered
            ? ColorTokens.accentDanger.withValues(alpha: 0.9)
            : ColorTokens.accentDanger;
      case _ButtonVariant.secondary:
      case _ButtonVariant.ghost:
        return _hovered
            ? Colors.black.withValues(alpha: 0.06)
            : Colors.transparent;
    }
  }

  Color _fg(bool disabled) {
    if (disabled) return ColorTokens.textTertiaryLight;
    switch (widget.variant) {
      case _ButtonVariant.primary:
      case _ButtonVariant.danger:
        return Colors.white;
      case _ButtonVariant.secondary:
      case _ButtonVariant.ghost:
        return ColorTokens.accentPrimary;
    }
  }

  Border? _border() {
    switch (widget.variant) {
      case _ButtonVariant.secondary:
        return Border.all(
            color: ColorTokens.accentPrimary.withValues(alpha: 0.5));
      case _ButtonVariant.primary:
      case _ButtonVariant.ghost:
      case _ButtonVariant.danger:
        return null;
    }
  }
}
