import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/tokens/color_tokens.dart';
import '../../theme/tokens/spacing_tokens.dart';
import '../../theme/tokens/typography_tokens.dart';
import '../../design_system/tokens/border_tokens.dart';

enum DlToastVariant { info, success, warning, error }

class DlToastMessage {
  DlToastMessage({
    required this.message,
    required this.variant,
  }) : id = DateTime.now().microsecondsSinceEpoch;

  final int id;
  final String message;
  final DlToastVariant variant;
}

class DlToastNotifier extends Notifier<List<DlToastMessage>> {
  @override
  List<DlToastMessage> build() => [];

  void show(String message, {DlToastVariant variant = DlToastVariant.info}) {
    final toast = DlToastMessage(message: message, variant: variant);
    state = [...state, toast];
  }

  void dismiss(int id) {
    state = state.where((t) => t.id != id).toList();
  }
}

final dlToastProvider = NotifierProvider<DlToastNotifier, List<DlToastMessage>>(
  DlToastNotifier.new,
);

class DlToastOverlay extends ConsumerWidget {
  const DlToastOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toasts = ref.watch(dlToastProvider);
    return Stack(
      children: [
        child,
        if (toasts.isNotEmpty)
          Positioned(
            bottom: SpacingTokens.xl,
            right: SpacingTokens.xl,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: toasts.map((t) => _DlToastItem(toast: t)).toList(),
            ),
          ),
      ],
    );
  }
}

class _DlToastItem extends ConsumerStatefulWidget {
  const _DlToastItem({required this.toast});
  final DlToastMessage toast;

  @override
  ConsumerState<_DlToastItem> createState() => _DlToastItemState();
}

class _DlToastItemState extends ConsumerState<_DlToastItem> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        ref.read(dlToastProvider.notifier).dismiss(widget.toast.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final color = _color(widget.toast.variant);
    return Container(
      margin: const EdgeInsets.only(top: SpacingTokens.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: SpacingTokens.lg,
        vertical: SpacingTokens.sm,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2028),
        borderRadius: BorderRadius.circular(BorderTokens.radiusMd),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.toast.message,
            style: TypographyTokens.bodyMedium.copyWith(color: Colors.white),
          ),
          const SizedBox(width: SpacingTokens.sm),
          GestureDetector(
            onTap: () =>
                ref.read(dlToastProvider.notifier).dismiss(widget.toast.id),
            child: Icon(Icons.close,
                size: 12, color: Colors.white.withValues(alpha: 0.6)),
          ),
        ],
      ),
    );
  }

  Color _color(DlToastVariant v) {
    switch (v) {
      case DlToastVariant.success:
        return ColorTokens.accentSuccess;
      case DlToastVariant.warning:
        return ColorTokens.accentWarning;
      case DlToastVariant.error:
        return ColorTokens.accentDanger;
      case DlToastVariant.info:
        return ColorTokens.accentPrimary;
    }
  }
}
