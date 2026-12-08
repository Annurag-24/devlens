import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class DlSplitPane extends StatefulWidget {
  const DlSplitPane({
    super.key,
    required this.first,
    required this.second,
    this.initialRatio = 0.5,
    this.minRatio = 0.15,
    this.maxRatio = 0.85,
    this.axis = Axis.horizontal,
  });

  final Widget first;
  final Widget second;
  final double initialRatio;
  final double minRatio;
  final double maxRatio;
  final Axis axis;

  @override
  State<DlSplitPane> createState() => _DlSplitPaneState();
}

class _DlSplitPaneState extends State<DlSplitPane> {
  late double _ratio;

  @override
  void initState() {
    super.initState();
    _ratio = widget.initialRatio;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final total = widget.axis == Axis.horizontal
            ? constraints.maxWidth
            : constraints.maxHeight;

        const dividerSize = 1.0;
        final firstSize = (total - dividerSize) * _ratio;
        final secondSize = (total - dividerSize) * (1 - _ratio);

        final divider = MouseRegion(
          cursor: widget.axis == Axis.horizontal
              ? SystemMouseCursors.resizeColumn
              : SystemMouseCursors.resizeRow,
          child: GestureDetector(
            onPanUpdate: (details) {
              final delta = widget.axis == Axis.horizontal
                  ? details.delta.dx
                  : details.delta.dy;
              final newRatio = (_ratio + delta / total).clamp(
                widget.minRatio,
                widget.maxRatio,
              );
              setState(() => _ratio = newRatio);
            },
            child: Container(
              width: widget.axis == Axis.horizontal ? 1 : double.infinity,
              height: widget.axis == Axis.vertical ? 1 : double.infinity,
              color: colors.border,
            ),
          ),
        );

        if (widget.axis == Axis.horizontal) {
          return Row(
            children: [
              SizedBox(width: firstSize, child: widget.first),
              divider,
              SizedBox(width: secondSize, child: widget.second),
            ],
          );
        } else {
          return Column(
            children: [
              SizedBox(height: firstSize, child: widget.first),
              divider,
              SizedBox(height: secondSize, child: widget.second),
            ],
          );
        }
      },
    );
  }
}
