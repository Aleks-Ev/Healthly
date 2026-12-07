import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme.dart';

enum ButtonTone {
  /// Оливковая кнопка формы («Create Account →»)
  olive,

  /// Глубокий зелёный, «таблетка» («Start Your Journey →» на лендинге)
  dark,

  /// Белая кнопка второго плана («Sign In»)
  soft,
}

/// Кнопка из макетов: крупная, скруглённая, со стрелкой справа и состоянием загрузки.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = ButtonTone.olive,
    this.loading = false,
    this.arrow = true,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonTone tone;
  final bool loading;
  final bool arrow;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      ButtonTone.olive => (AppColors.accentGreen, Colors.white),
      ButtonTone.dark => (AppColors.bgDark, Colors.white),
      ButtonTone.soft => (AppColors.bgCard, AppColors.textPrimary),
    };
    final radius = tone == ButtonTone.dark ? 30.0 : 14.0;
    final enabled = onPressed != null && !loading;

    final content = loading
        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: fg)),
              if (arrow) ...[
                const SizedBox(width: 10),
                Icon(Icons.arrow_forward, size: 20, color: fg),
              ],
            ],
          );

    final button = Material(
      color: enabled ? bg : bg.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(radius),
      elevation: tone == ButtonTone.soft ? 0 : 1,
      shadowColor: Colors.black.withValues(alpha: 0.15),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: enabled ? onPressed : null,
        child: Container(
          height: 56,
          padding: EdgeInsets.symmetric(horizontal: tone == ButtonTone.dark ? 24 : 20),
          alignment: Alignment.center,
          decoration: tone == ButtonTone.soft
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: AppColors.borderLight),
                )
              : null,
          child: tone == ButtonTone.dark && !loading
              ? Row(children: [
                  Expanded(
                    child: Text(label, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: fg)),
                  ),
                  Icon(Icons.arrow_forward, size: 20, color: fg),
                ])
              : content,
        ),
      ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
