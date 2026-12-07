import 'package:flutter/material.dart';
import '../../theme/tokens/color_tokens.dart';
import '../../theme/tokens/spacing_tokens.dart';
import '../../theme/tokens/typography_tokens.dart';
import '../../theme/app_theme.dart';

class DlColumnDef {
  const DlColumnDef({
    required this.label,
    this.flex = 1,
    this.mono = false,
  });

  final String label;
  final int flex;
  final bool mono;
}

class DlDataTable extends StatefulWidget {
  const DlDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.emptyState,
    this.onRowTap,
    this.selectedIndex,
  });

  final List<DlColumnDef> columns;
  final List<List<Widget>> rows;
  final Widget? emptyState;
  final ValueChanged<int>? onRowTap;
  final int? selectedIndex;

  @override
  State<DlDataTable> createState() => _DlDataTableState();
}

class _DlDataTableState extends State<DlDataTable> {
  int? _hoveredIndex;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    return Column(
      children: [
        _TableHeader(columns: widget.columns, colors: colors),
        Divider(height: 1, thickness: 1, color: colors.border),
        Expanded(
          child: widget.rows.isEmpty
              ? (widget.emptyState ?? const SizedBox.shrink())
              : ListView.builder(
                  itemCount: widget.rows.length,
                  itemBuilder: (context, i) {
                    final isSelected = widget.selectedIndex == i;
                    final isHovered = _hoveredIndex == i;
                    return MouseRegion(
                      onEnter: (_) => setState(() => _hoveredIndex = i),
                      onExit: (_) => setState(() => _hoveredIndex = null),
                      child: GestureDetector(
                        onTap: () => widget.onRowTap?.call(i),
                        child: Container(
                          height: SpacingTokens.itemHeight,
                          color: isSelected
                              ? ColorTokens.accentPrimary
                                  .withValues(alpha: 0.08)
                              : isHovered
                                  ? colors.border.withValues(alpha: 0.5)
                                  : Colors.transparent,
                          child: Row(
                            children: [
                              for (int j = 0; j < widget.columns.length; j++)
                                Expanded(
                                  flex: widget.columns[j].flex,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: SpacingTokens.sm,
                                    ),
                                    child: DefaultTextStyle(
                                      style: (widget.columns[j].mono
                                              ? TypographyTokens.bodyMediumMono
                                              : TypographyTokens.bodyMedium)
                                          .copyWith(color: colors.textPrimary),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      child: j < widget.rows[i].length
                                          ? widget.rows[i][j]
                                          : const SizedBox.shrink(),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.columns, required this.colors});

  final List<DlColumnDef> columns;
  final DevLensColorExtension colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: SpacingTokens.itemHeight,
      child: Row(
        children: columns
            .map(
              (col) => Expanded(
                flex: col.flex,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: SpacingTokens.sm),
                  child: Text(
                    col.label.toUpperCase(),
                    style: TypographyTokens.labelSmall
                        .copyWith(color: colors.textTertiary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
