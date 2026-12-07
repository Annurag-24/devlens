import 'package:flutter/material.dart';
import '../theme/tokens/spacing_tokens.dart';
import '../theme/tokens/typography_tokens.dart';
import '../theme/app_theme.dart';
import '../design_system/components/dl_breadcrumb.dart';

class DlWorkspaceLayout extends StatelessWidget {
  const DlWorkspaceLayout({
    super.key,
    required this.title,
    required this.child,
    this.description,
    this.actions = const [],
    this.breadcrumbs,
    this.inspector,
    this.toolbar,
  });

  final String title;
  final String? description;
  final List<Widget> actions;
  final Widget child;
  final Widget? inspector;
  final List<String>? breadcrumbs;
  final Widget? toolbar;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    final header = Container(
      padding: const EdgeInsets.fromLTRB(
        SpacingTokens.xl,
        SpacingTokens.lg,
        SpacingTokens.xl,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (breadcrumbs != null) ...[
            DlBreadcrumb(segments: breadcrumbs!),
            const SizedBox(height: SpacingTokens.sm),
          ],
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TypographyTokens.titleMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    if (description != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          description!,
                          style: TypographyTokens.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(width: SpacingTokens.sm),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: actions
                      .expand(
                          (w) => [w, const SizedBox(width: SpacingTokens.xs)])
                      .toList()
                    ..removeLast(),
                ),
              ],
            ],
          ),
          if (toolbar != null) ...[
            const SizedBox(height: SpacingTokens.md),
            toolbar!,
          ],
          const SizedBox(height: SpacingTokens.md),
          Divider(height: 1, color: colors.border),
        ],
      ),
    );

    final content = inspector != null
        ? Row(
            children: [
              Expanded(child: child),
              VerticalDivider(width: 1, thickness: 1, color: colors.border),
              SizedBox(width: 320, child: inspector!),
            ],
          )
        : child;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        Expanded(child: content),
      ],
    );
  }
}
