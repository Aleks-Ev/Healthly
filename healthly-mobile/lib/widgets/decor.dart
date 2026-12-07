import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Едва заметный фон экранов входа из макета: концентрические круги в правом верхнем углу
/// и линия пульса.
class SoftBackground extends StatelessWidget {
  const SoftBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: _RingsPainter())),
        child,
      ],
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.accentSoft.withValues(alpha: 0.28);
    final center = Offset(size.width + 10, 40);
    for (var r = 40.0; r <= 200; r += 32) {
      canvas.drawCircle(center, r, ring);
    }

    // линия пульса
    final pulse = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.accentSoft.withValues(alpha: 0.5);
    const y = 112.0;
    final x = size.width * 0.66;
    final path = Path()
      ..moveTo(x, y)
      ..lineTo(x + 18, y)
      ..lineTo(x + 24, y - 10)
      ..lineTo(x + 30, y + 8)
      ..lineTo(x + 35, y)
      ..lineTo(x + 70, y);
    canvas.drawPath(path, pulse);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Две веточки с листьями — иллюстрация с лендинга.
class LeavesIllustration extends StatelessWidget {
  const LeavesIllustration({super.key, this.height = 110});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: height * 1.7,
      child: const CustomPaint(painter: _LeavesPainter()),
    );
  }
}

class _LeavesPainter extends CustomPainter {
  const _LeavesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _branch(canvas, Offset(size.width * 0.3, size.height), size.height * 0.95, -0.18,
        AppColors.accentSoft, AppColors.accentGreen);
    _branch(canvas, Offset(size.width * 0.7, size.height * 0.98), size.height * 0.9, 0.2,
        AppColors.bgDark, AppColors.accentGreen);

    // три точки-«искры», как в макете
    final dot = Paint()..color = AppColors.accentGreen.withValues(alpha: 0.6);
    canvas.drawCircle(Offset(size.width * 0.47, size.height * 0.2), 1.6, dot);
    canvas.drawCircle(Offset(size.width * 0.53, size.height * 0.75), 1.4, dot);
    canvas.drawCircle(Offset(size.width * 0.12, size.height * 0.55), 1.2, dot);
  }

  void _branch(Canvas canvas, Offset base, double length, double tilt, Color leaf, Color stem) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(tilt);

    final stemPaint = Paint()
      ..color = stem
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final stemPath = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(length * 0.08, -length * 0.5, 0, -length);
    canvas.drawPath(stemPath, stemPaint);

    final leafPaint = Paint()..color = leaf;
    const count = 6;
    for (var i = 0; i < count; i++) {
      final t = 0.22 + i * 0.13;
      final y = -length * t;
      final side = i.isEven ? 1.0 : -1.0;
      final leafLen = length * (0.24 - i * 0.02);
      canvas.save();
      canvas.translate(length * 0.04, y);
      canvas.rotate(side * (math.pi / 3.2));
      final rect = Rect.fromCenter(center: Offset(0, -leafLen / 2), width: leafLen * 0.42, height: leafLen);
      canvas.drawOval(rect, leafPaint);
      canvas.restore();
    }
    // верхний листок
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, -length - length * 0.07), width: length * 0.09, height: length * 0.18),
      leafPaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
