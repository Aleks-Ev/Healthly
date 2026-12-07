import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme.dart';

/// Логотип как в макете: зелёный «плюс» в скруглённом квадрате + слово Healthly.
class HealthlyLogo extends StatelessWidget {
  const HealthlyLogo({super.key, this.size = 26, this.showMark = true});

  final double size; // размер текста
  final bool showMark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showMark) ...[
          HealthlyMark(size: size * 1.45),
          SizedBox(width: size * 0.4),
        ],
        Text(
          'Healthly',
          style: GoogleFonts.inter(
            fontSize: size,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}

class HealthlyMark extends StatelessWidget {
  const HealthlyMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    final bar = size * 0.2;
    final length = size * 0.56;
    final radius = Radius.circular(bar * 0.35);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: AppColors.bgSecondary, borderRadius: BorderRadius.circular(size * 0.28)),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: length,
            height: bar,
            decoration: BoxDecoration(color: AppColors.accentGreen, borderRadius: BorderRadius.all(radius)),
          ),
          Container(
            width: bar,
            height: length,
            decoration: BoxDecoration(color: AppColors.accentGreen, borderRadius: BorderRadius.all(radius)),
          ),
        ],
      ),
    );
  }
}
