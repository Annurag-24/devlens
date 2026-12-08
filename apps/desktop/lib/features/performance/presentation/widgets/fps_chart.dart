import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../domain/performance_record.dart';

class FpsChart extends StatelessWidget {
  const FpsChart({super.key, required this.batches});

  final List<FrameBatchRecord> batches;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Container(
      height: 140,
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: batches.isEmpty
          ? Center(
              child: Text('No frame data',
                  style: TypographyTokens.bodySmall
                      .copyWith(color: colors.textTertiary)))
          : CustomPaint(
              painter: _FpsChartPainter(
                batches: batches.reversed.take(60).toList(),
                lineColor: const Color(0xFF5B7CF6),
                gridColor: colors.border,
                labelColor: colors.textTertiary,
              ),
              size: Size.infinite,
            ),
    );
  }
}

class _FpsChartPainter extends CustomPainter {
  _FpsChartPainter({
    required this.batches,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
  });

  final List<FrameBatchRecord> batches;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;

  static const _paddingLeft = 36.0;
  static const _paddingBottom = 20.0;
  static const _paddingTop = 8.0;
  static const _paddingRight = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (batches.isEmpty) return;

    final chartW = size.width - _paddingLeft - _paddingRight;
    final chartH = size.height - _paddingBottom - _paddingTop;

    final fpsList = batches.map((b) => b.averageFps).toList();
    final maxFps = math.max(fpsList.reduce(math.max), 60.0);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.5;
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final fillPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    final labelStyle =
        TextStyle(color: labelColor, fontSize: 9, fontFamily: 'JetBrains Mono');

    // Grid lines
    for (final fps in [0.0, 30.0, 60.0]) {
      final y = _paddingTop + chartH * (1 - fps / maxFps);
      canvas.drawLine(Offset(_paddingLeft, y),
          Offset(size.width - _paddingRight, y), gridPaint);
      _drawLabel(canvas, '${fps.toInt()}', Offset(2, y - 6), labelStyle);
    }

    // Data
    final stepX = chartW / math.max(fpsList.length - 1, 1);
    final points = <Offset>[];
    for (var i = 0; i < fpsList.length; i++) {
      final x = _paddingLeft + i * stepX;
      final y = _paddingTop + chartH * (1 - fpsList[i] / maxFps);
      points.add(Offset(x, y));
    }

    final fillPath = Path()
      ..moveTo(points.first.dx, _paddingTop + chartH)
      ..lineTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      fillPath.lineTo(p.dx, p.dy);
    }
    fillPath
      ..lineTo(points.last.dx, _paddingTop + chartH)
      ..close();
    canvas.drawPath(fillPath, fillPaint);

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      linePath.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(linePath, linePaint);
  }

  void _drawLabel(Canvas canvas, String text, Offset offset, TextStyle style) {
    final span = TextSpan(text: text, style: style);
    final tp = TextPainter(text: span, textDirection: TextDirection.ltr);
    tp.layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(_FpsChartPainter old) => old.batches != batches;
}
