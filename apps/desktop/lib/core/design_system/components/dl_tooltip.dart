import 'package:flutter/material.dart';
import '../../theme/tokens/typography_tokens.dart';

class DlTooltip extends StatelessWidget {
  const DlTooltip({super.key, required this.message, required this.child});

  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: message,
      textStyle: TypographyTokens.bodySmall.copyWith(color: Colors.white),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2028),
        borderRadius: BorderRadius.circular(4),
      ),
      waitDuration: const Duration(milliseconds: 600),
      child: child,
    );
  }
}
