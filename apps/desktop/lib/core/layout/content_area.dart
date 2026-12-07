import 'package:flutter/material.dart';
import '../theme/tokens/spacing_tokens.dart';

class DlContentArea extends StatelessWidget {
  const DlContentArea({
    super.key,
    required this.child,
    this.padding,
    this.scrollable = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final p = padding ?? const EdgeInsets.all(SpacingTokens.xl);
    final padded = Padding(padding: p, child: child);
    return scrollable ? SingleChildScrollView(child: padded) : padded;
  }
}
