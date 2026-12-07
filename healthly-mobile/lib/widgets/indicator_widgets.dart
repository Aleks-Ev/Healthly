import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../api/models.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import '../utils/format.dart';

/// Бейдж статуса: «Within range» (мятный), «Out of range» (терракота), «Critical» (красный).
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.isAbnormal, this.isCritical = false});

  final bool isAbnormal;
  final bool isCritical;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final (label, bg, fg) = isCritical
        ? (s.critical, AppColors.criticalBg, AppColors.critical)
        : isAbnormal
            ? (s.outOfRange, AppColors.abnormalBg, AppColors.abnormal)
            : (s.withinRange, AppColors.accentMint, AppColors.accentMintText);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

/// Шкала как в макете («Vitamin D 78 ▬▬▬»): полоса нормы и точка — где сейчас значение.
class RangeBar extends StatelessWidget {
  const RangeBar({super.key, required this.value, required this.range, required this.color});

  final double value;
  final ParsedRange range;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 12,
      width: double.infinity,
      child: CustomPaint(painter: _RangeBarPainter(value, range, color)),
    );
  }
}

class _RangeBarPainter extends CustomPainter {
  _RangeBarPainter(this.value, this.range, this.color);

  final double value;
  final ParsedRange range;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = range.min;
    final hi = range.max;

    // Масштаб шкалы: норма занимает середину, по краям — запас; значение всегда помещается.
    double start;
    double end;
    if (lo != null && hi != null) {
      final span = math.max(hi - lo, 0.0001);
      start = lo - span * 0.6;
      end = hi + span * 0.6;
    } else if (hi != null) {
      start = 0;
      end = hi * 1.6;
    } else {
      start = 0;
      end = lo! * 2;
    }
    start = math.min(start, value);
    end = math.max(end, value);
    if (lo == null || hi == null) start = math.min(start, 0);
    final width = end - start == 0 ? 1.0 : end - start;
    double x(double v) => ((v - start) / width).clamp(0.0, 1.0).toDouble() * size.width;

    final cy = size.height / 2;
    const thickness = 6.0;
    final track = Paint()..color = AppColors.borderLight;
    canvas.drawRRect(
      RRect.fromLTRBR(0, cy - thickness / 2, size.width, cy + thickness / 2, const Radius.circular(3)),
      track,
    );

    final bandStart = lo == null ? 0.0 : x(lo);
    final bandEnd = hi == null ? size.width : x(hi);
    canvas.drawRRect(
      RRect.fromLTRBR(bandStart, cy - thickness / 2, bandEnd, cy + thickness / 2, const Radius.circular(3)),
      Paint()..color = AppColors.accentSoft,
    );

    final dx = x(value);
    canvas.drawCircle(Offset(dx, cy), 6, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(dx, cy), 4.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _RangeBarPainter old) =>
      old.value != value || old.range.min != range.min || old.range.max != range.max || old.color != color;
}

/// Строка показателя: название, значение, шкала нормы, референс и бейдж статуса.
class ResultRow extends StatelessWidget {
  const ResultRow({
    super.key,
    required this.testName,
    required this.value,
    required this.unit,
    required this.referenceRange,
    required this.isAbnormal,
    required this.isCritical,
  });

  ResultRow.fromIndicator(ReportIndicator i, {super.key})
      : testName = i.testName,
        value = i.latestValue,
        unit = i.unit,
        referenceRange = i.referenceRange,
        isAbnormal = i.isAbnormal,
        isCritical = i.isCritical;

  ResultRow.fromResult(TestResult r, {super.key})
      : testName = r.testName,
        value = r.value,
        unit = r.unit,
        referenceRange = r.referenceRange,
        isAbnormal = r.isAbnormal,
        isCritical = r.isCritical;

  final String testName;
  final String value;
  final String unit;
  final String referenceRange;
  final bool isAbnormal;
  final bool isCritical;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final numeric = parseValue(value);
    final range = ParsedRange.tryParse(referenceRange);
    final color = isCritical
        ? AppColors.critical
        : isAbnormal
            ? AppColors.abnormal
            : AppColors.bgDark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(testName, style: GoogleFonts.inter(fontSize: 14.5, fontWeight: FontWeight.w500)),
              ),
              Text(value, style: GoogleFonts.inter(fontSize: 19, fontWeight: FontWeight.w600, color: color)),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(unit, style: GoogleFonts.inter(fontSize: 11.5, color: AppColors.textSecondary)),
                ),
              ],
            ],
          ),
          if (numeric != null && range != null) ...[
            const SizedBox(height: 8),
            RangeBar(value: numeric, range: range, color: color),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              if (referenceRange.isNotEmpty)
                Expanded(
                  child: Text('${s.reference}: $referenceRange',
                      style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
                )
              else
                const Spacer(),
              StatusBadge(isAbnormal: isAbnormal, isCritical: isCritical),
            ],
          ),
        ],
      ),
    );
  }
}
