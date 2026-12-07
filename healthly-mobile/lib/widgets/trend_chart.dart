import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../api/models.dart';
import '../theme.dart';

/// Линейный график одного показателя, нарисованный вручную (CustomPainter) в стиле виджета Figma
/// «Progress, not perfection» и графика на сайте:
///   • линия — глубокий шалфей с мягкой заливкой вниз, без рамок;
///   • полоса нормы — мятная, с пунктирными границами и подписью;
///   • точки: в норме — полые, вне нормы — терракота, критические — красные с ореолом;
///   • касание выбирает ближайшую точку (вертикальная пунктирная линия).
class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.points,
    required this.referenceMin,
    required this.referenceMax,
    required this.xLabel,
    required this.normalLabel,
    required this.selectedIndex,
    required this.onSelect,
    this.height = 220,
  });

  final List<TrendPoint> points; // от старых к новым, минимум 2
  final double? referenceMin;
  final double? referenceMax;
  final String Function(DateTime) xLabel;
  final String normalLabel;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final geometry = _Geometry(Size(constraints.maxWidth, height), points, referenceMin, referenceMax);
          void select(Offset position) => onSelect(geometry.nearestIndex(position.dx));
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => select(d.localPosition),
            onHorizontalDragUpdate: (d) => select(d.localPosition),
            child: CustomPaint(
              size: Size(constraints.maxWidth, height),
              painter: _TrendPainter(
                geometry: geometry,
                selectedIndex: selectedIndex,
                xLabel: xLabel,
                normalLabel: normalLabel,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Пересчёт «значение / дата → пиксели». Общий для рисования и для поиска точки по касанию.
class _Geometry {
  _Geometry(this.size, this.points, this.refMin, this.refMax) {
    final values = [for (final p in points) p.value, if (refMin != null) refMin!, if (refMax != null) refMax!];
    var lo = values.reduce(math.min);
    var hi = values.reduce(math.max);
    if (hi - lo < 1e-9) {
      lo -= 1;
      hi += 1;
    }
    final pad = (hi - lo) * 0.18;
    minY = lo - pad;
    maxY = hi + pad;
    // Не уходим ниже нуля, если все значения положительные
    if (lo >= 0 && minY < 0) minY = 0;

    minT = points.first.measuredAt.millisecondsSinceEpoch.toDouble();
    maxT = points.last.measuredAt.millisecondsSinceEpoch.toDouble();
  }

  static const left = 40.0;
  static const right = 14.0;
  static const top = 14.0;
  static const bottom = 26.0;

  final Size size;
  final List<TrendPoint> points;
  final double? refMin;
  final double? refMax;
  late double minY;
  late double maxY;
  late double minT;
  late double maxT;

  Rect get plot => Rect.fromLTRB(left, top, size.width - right, size.height - bottom);

  double x(DateTime t) {
    final span = maxT - minT;
    if (span <= 0) return plot.center.dx;
    return plot.left + (t.millisecondsSinceEpoch - minT) / span * plot.width;
  }

  double y(double v) => plot.bottom - (v - minY) / (maxY - minY) * plot.height;

  Offset at(int i) => Offset(x(points[i].measuredAt), y(points[i].value));

  int nearestIndex(double dx) {
    var best = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < points.length; i++) {
      final d = (at(i).dx - dx).abs();
      if (d < bestDistance) {
        best = i;
        bestDistance = d;
      }
    }
    return best;
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.geometry,
    required this.selectedIndex,
    required this.xLabel,
    required this.normalLabel,
  });

  final _Geometry geometry;
  final int selectedIndex;
  final String Function(DateTime) xLabel;
  final String normalLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    final plot = g.plot;

    _drawGrid(canvas, g, plot);
    _drawNormalBand(canvas, g, plot);
    _drawLine(canvas, g, plot);
    _drawXLabels(canvas, g, plot);
    _drawSelection(canvas, g, plot);
    _drawPoints(canvas, g);
  }

  void _drawGrid(Canvas canvas, _Geometry g, Rect plot) {
    final grid = Paint()
      ..color = AppColors.borderLight
      ..strokeWidth = 1;
    const lines = 4;
    for (var i = 0; i <= lines; i++) {
      final v = g.minY + (g.maxY - g.minY) * i / lines;
      final yy = g.y(v);
      canvas.drawLine(Offset(plot.left, yy), Offset(plot.right, yy), grid);
      _text(canvas, _formatAxis(v), Offset(plot.left - 8, yy), align: _Align.rightMiddle, size: 10.5);
    }
  }

  void _drawNormalBand(Canvas canvas, _Geometry g, Rect plot) {
    if (g.refMin == null && g.refMax == null) return;
    final top = g.refMax == null ? plot.top : g.y(g.refMax!).clamp(plot.top, plot.bottom).toDouble();
    final bottom = g.refMin == null ? plot.bottom : g.y(g.refMin!).clamp(plot.top, plot.bottom).toDouble();
    if (bottom - top < 1) return;

    canvas.drawRect(
      Rect.fromLTRB(plot.left, top, plot.right, bottom),
      Paint()..color = AppColors.accentMint.withValues(alpha: 0.75),
    );
    final dash = Paint()
      ..color = AppColors.accentSoft
      ..strokeWidth = 1;
    if (g.refMax != null) _dashedLine(canvas, Offset(plot.left, top), Offset(plot.right, top), dash);
    if (g.refMin != null) _dashedLine(canvas, Offset(plot.left, bottom), Offset(plot.right, bottom), dash);
    _text(canvas, normalLabel, Offset(plot.right - 6, top + 4),
        align: _Align.rightTop, size: 10.5, color: AppColors.accentMintText, weight: FontWeight.w600);
  }

  void _drawLine(Canvas canvas, _Geometry g, Rect plot) {
    final pts = [for (var i = 0; i < g.points.length; i++) g.at(i)];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      // Плавная кривая без «перелётов»: контрольные точки на середине по X
      final midX = (pts[i - 1].dx + pts[i].dx) / 2;
      path.cubicTo(midX, pts[i - 1].dy, midX, pts[i].dy, pts[i].dx, pts[i].dy);
    }

    final fill = Path.from(path)
      ..lineTo(pts.last.dx, plot.bottom)
      ..lineTo(pts.first.dx, plot.bottom)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.bgDark.withValues(alpha: 0.16), AppColors.bgDark.withValues(alpha: 0)],
        ).createShader(plot),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.bgDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawXLabels(Canvas canvas, _Geometry g, Rect plot) {
    final n = g.points.length;
    // Не больше 4 подписей, чтобы не налезали друг на друга
    final indices = n <= 4 ? List.generate(n, (i) => i) : {0, (n - 1) ~/ 3, 2 * (n - 1) ~/ 3, n - 1}.toList();
    String? previous;
    for (final i in indices) {
      final label = xLabel(g.points[i].measuredAt);
      if (label == previous) continue;
      previous = label;
      final align = i == 0
          ? _Align.leftTop
          : i == n - 1
              ? _Align.rightTop
              : _Align.centerTop;
      _text(canvas, label, Offset(g.at(i).dx, plot.bottom + 8), align: align, size: 10.5);
    }
  }

  void _drawSelection(Canvas canvas, _Geometry g, Rect plot) {
    if (selectedIndex < 0 || selectedIndex >= g.points.length) return;
    final p = g.at(selectedIndex);
    _dashedLine(
      canvas,
      Offset(p.dx, plot.top),
      Offset(p.dx, plot.bottom),
      Paint()
        ..color = AppColors.textMuted
        ..strokeWidth = 1,
    );
  }

  void _drawPoints(Canvas canvas, _Geometry g) {
    for (var i = 0; i < g.points.length; i++) {
      final point = g.points[i];
      final c = g.at(i);
      final selected = i == selectedIndex;
      final r = selected ? 6.5 : 4.5;
      if (point.isCritical) {
        canvas.drawCircle(c, r + 5, Paint()..color = AppColors.critical.withValues(alpha: 0.18));
        canvas.drawCircle(c, r, Paint()..color = AppColors.critical);
      } else if (point.isAbnormal) {
        canvas.drawCircle(c, r + 1.5, Paint()..color = Colors.white);
        canvas.drawCircle(c, r, Paint()..color = AppColors.abnormal);
      } else {
        canvas.drawCircle(c, r, Paint()..color = Colors.white);
        canvas.drawCircle(
          c,
          r,
          Paint()
            ..color = AppColors.bgDark
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  void _dashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 4.0;
    const gap = 4.0;
    final total = (b - a).distance;
    if (total == 0) return;
    final dir = (b - a) / total;
    var d = 0.0;
    while (d < total) {
      final end = math.min(d + dash, total);
      canvas.drawLine(a + dir * d, a + dir * end, paint);
      d += dash + gap;
    }
  }

  void _text(
    Canvas canvas,
    String text,
    Offset anchor, {
    required _Align align,
    double size = 11,
    Color color = AppColors.textSecondary,
    FontWeight weight = FontWeight.w400,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: GoogleFonts.inter(fontSize: size, color: color, fontWeight: weight)),
      textDirection: TextDirection.ltr,
    )..layout();
    final offset = switch (align) {
      _Align.rightMiddle => Offset(anchor.dx - painter.width, anchor.dy - painter.height / 2),
      _Align.rightTop => Offset(anchor.dx - painter.width, anchor.dy),
      _Align.leftTop => Offset(anchor.dx, anchor.dy),
      _Align.centerTop => Offset(anchor.dx - painter.width / 2, anchor.dy),
    };
    painter.paint(canvas, offset);
  }

  static String _formatAxis(double v) {
    final abs = v.abs();
    if (abs >= 100) return v.round().toString();
    if (abs >= 10) return v.toStringAsFixed(abs % 1 < 0.05 ? 0 : 1);
    return v.toStringAsFixed(1);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) =>
      old.selectedIndex != selectedIndex || old.geometry.points != geometry.points || old.geometry.size != geometry.size;
}

enum _Align { rightMiddle, rightTop, leftTop, centerTop }
