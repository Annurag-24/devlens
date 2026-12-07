import 'package:flutter/material.dart';
import '../../theme/tokens/color_tokens.dart';
import '../../theme/tokens/typography_tokens.dart';
import '../../design_system/tokens/border_tokens.dart';

enum DlBadgeVariant {
  neutral,
  success,
  warning,
  danger,
  info,
  demo,
  comingSoon
}

class DlBadge extends StatelessWidget {
  const DlBadge({
    super.key,
    required this.label,
    this.variant = DlBadgeVariant.neutral,
  });

  final String label;
  final DlBadgeVariant variant;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(BorderTokens.radiusXs),
        border: Border.all(color: _borderColor, width: 0.5),
      ),
      child: Text(
        label,
        style: TypographyTokens.labelSmall.copyWith(color: _textColor),
      ),
    );
  }

  Color get _bgColor {
    switch (variant) {
      case DlBadgeVariant.success:
        return ColorTokens.accentSuccess.withValues(alpha: 0.12);
      case DlBadgeVariant.warning:
        return ColorTokens.accentWarning.withValues(alpha: 0.12);
      case DlBadgeVariant.danger:
        return ColorTokens.accentDanger.withValues(alpha: 0.12);
      case DlBadgeVariant.info:
        return ColorTokens.accentPrimary.withValues(alpha: 0.1);
      case DlBadgeVariant.demo:
        return const Color(0xFFE040FB).withValues(alpha: 0.1);
      case DlBadgeVariant.comingSoon:
        return Colors.black.withValues(alpha: 0.05);
      case DlBadgeVariant.neutral:
        return Colors.black.withValues(alpha: 0.05);
    }
  }

  Color get _borderColor {
    switch (variant) {
      case DlBadgeVariant.success:
        return ColorTokens.accentSuccess.withValues(alpha: 0.3);
      case DlBadgeVariant.warning:
        return ColorTokens.accentWarning.withValues(alpha: 0.3);
      case DlBadgeVariant.danger:
        return ColorTokens.accentDanger.withValues(alpha: 0.3);
      case DlBadgeVariant.info:
        return ColorTokens.accentPrimary.withValues(alpha: 0.25);
      case DlBadgeVariant.demo:
        return const Color(0xFFE040FB).withValues(alpha: 0.25);
      case DlBadgeVariant.comingSoon:
        return Colors.black.withValues(alpha: 0.1);
      case DlBadgeVariant.neutral:
        return Colors.black.withValues(alpha: 0.1);
    }
  }

  Color get _textColor {
    switch (variant) {
      case DlBadgeVariant.success:
        return ColorTokens.accentSuccess;
      case DlBadgeVariant.warning:
        return ColorTokens.accentWarning;
      case DlBadgeVariant.danger:
        return ColorTokens.accentDanger;
      case DlBadgeVariant.info:
        return ColorTokens.accentPrimary;
      case DlBadgeVariant.demo:
        return const Color(0xFFAA00CC);
      case DlBadgeVariant.comingSoon:
        return ColorTokens.textSecondaryLight;
      case DlBadgeVariant.neutral:
        return ColorTokens.textSecondaryLight;
    }
  }
}

class DlMethodBadge extends StatelessWidget {
  const DlMethodBadge({super.key, required this.method});
  final String method;

  @override
  Widget build(BuildContext context) {
    return DlBadge(label: method, variant: _variantFor(method));
  }

  DlBadgeVariant _variantFor(String m) {
    switch (m.toUpperCase()) {
      case 'GET':
        return DlBadgeVariant.info;
      case 'POST':
        return DlBadgeVariant.success;
      case 'PUT':
      case 'PATCH':
        return DlBadgeVariant.warning;
      case 'DELETE':
        return DlBadgeVariant.danger;
      default:
        return DlBadgeVariant.neutral;
    }
  }
}

class DlStatusBadge extends StatelessWidget {
  const DlStatusBadge({super.key, required this.status});
  final int status;

  @override
  Widget build(BuildContext context) {
    final variant = status >= 500
        ? DlBadgeVariant.danger
        : status >= 400
            ? DlBadgeVariant.warning
            : status >= 200
                ? DlBadgeVariant.success
                : DlBadgeVariant.neutral;
    return DlBadge(label: status.toString(), variant: variant);
  }
}
