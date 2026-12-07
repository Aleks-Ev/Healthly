import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../l10n/strings.dart';
import '../theme.dart';
import '../widgets/logo.dart';

/// Healthly ID на весь экран — показать в лаборатории. QR кодирует ровно текст кода (MOBILE_HANDOFF.md §7):
/// сканер лаборатории «печатает» его в поле поиска как клавиатура.
class HealthlyIdScreen extends StatelessWidget {
  const HealthlyIdScreen({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.healthlyId)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const HealthlyLogo(size: 22),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: QrImageView(
                    data: code,
                    size: 240,
                    padding: EdgeInsets.zero,
                    eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.textPrimary),
                    dataModuleStyle:
                        const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(height: 24),
                SelectableText(code,
                    style: GoogleFonts.inter(fontSize: 34, fontWeight: FontWeight.w600, letterSpacing: 3)),
                const SizedBox(height: 14),
                Text(s.healthlyIdScreenText,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(fontSize: 14, height: 1.5, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
