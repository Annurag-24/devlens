import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens/typography_tokens.dart';
import '../../domain/performance_record.dart';

class MemoryChart extends StatelessWidget {
  const MemoryChart({super.key, required this.records});

  final List<MemoryRecord> records;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DevLensColorExtension>()!;
    return Container(
      height: 140,
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: records.isEmpty
          ? Center(
              child: Text('No memory data',
                  style: TypographyTokens.bodySmall
                      .copyWith(color: colors.textTertiary)))
          : CustomPaint(
              painter: _MemoryChartPainter(
                records: records.reversed.take(120).toList(),
                lineColor: const Color(0xFF22C55E),
                gridColor: colors.border,
                labelColor: colors.textTertiary,
              ),
              size: Size.infinite,
            ),
    );
  }
}

class _MemoryChartPainter extends CustomPainter {
  _MemoryChartPainter({
    required this.records,
    required this.lineColor,
    required this.gridColor,
    required this.labelColor,
  });

  final List<MemoryRecord> records;
  final Color lineColor;
  final Color gridColor;
  final Color labelColor;

  static const _paddingLeft = 44.0;
  static const _paddingBottom = 20.0;
  static const _paddingTop = 8.0;
  static const _paddingRight = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (records.isEmpty) return;

    final chartW = size.width - _paddingLeft - _paddingRight;
    final chartH = size.height - _paddingBottom - _paddingTop;

    final mbList = records.map((r) => r.rssMb).toList();
    final maxMb = math.max(mbList.reduce(math.max) * 1.1, 1.0);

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

    final steps = [0.0, maxMb / 2, maxMb];
    for (final mb in steps) {
      final y = _paddingTop + chartH * (1 - mb / maxMb);
      canvas.drawLine(Offset(_paddingLeft, y),
          Offset(size.width - _paddingRight, y), gridPaint);
      _drawLabel(
          canvas, '${mb.toStringAsFixed(0)}M', Offset(2, y - 6), labelStyle);
    }

    final stepX = chartW / math.max(mbList.length - 1, 1);
    final points = <Offset>[];
    for (var i = 0; i < mbList.length; i++) {
      final x = _paddingLeft + i * stepX;
      final y = _paddingTop + chartH * (1 - mbList[i] / maxMb);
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
  bool shouldRepaint(_MemoryChartPainter old) => old.records != records;
}
