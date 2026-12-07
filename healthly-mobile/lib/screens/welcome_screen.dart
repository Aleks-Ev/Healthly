import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../state/locale_controller.dart';
import '../theme.dart';
import '../widgets/buttons.dart';
import '../widgets/decor.dart';
import '../widgets/form_widgets.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// Первый экран — верх лендинга из макета: «Live Healthily Ever After» + «Start Your Journey».
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      body: SoftBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text('healthly',
                              style: GoogleFonts.inter(
                                  fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.bgDark)),
                          const Spacer(),
                          const _LanguageToggle(),
                        ],
                      ),
                      const Spacer(),
                      Text(s.welcomeEyebrow.toUpperCase(), style: AppTheme.eyebrow(), textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      Text(s.welcomeTitle, textAlign: TextAlign.center, style: AppTheme.serif(44)),
                      const SizedBox(height: 16),
                      Text(
                        s.welcomeText,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(fontSize: 15, height: 1.5, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 28),
                      AppButton(
                        label: s.welcomeCta,
                        tone: ButtonTone.dark,
                        onPressed: () => Navigator.of(context)
                            .push(MaterialPageRoute<void>(builder: (_) => const RegisterScreen())),
                      ),
                      const SizedBox(height: 12),
                      PrivacyTagline(s.welcomeTrust),
                      const SizedBox(height: 28),
                      const LeavesIllustration(),
                      const Spacer(),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(child: Text(s.haveAccount, style: GoogleFonts.inter(fontSize: 14, color: AppColors.textSecondary))),
                          const SizedBox(width: 12),
                          AppButton(
                            label: s.signIn,
                            tone: ButtonTone.soft,
                            arrow: false,
                            expand: false,
                            onPressed: () => Navigator.of(context)
                                .push(MaterialPageRoute<void>(builder: (_) => const LoginScreen())),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      PrivacyTagline(s.privacyTagline),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Переключатель EN / TR.
class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleController>();
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final code in LocaleController.supported)
            GestureDetector(
              onTap: () => locale.setLanguage(code),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: locale.code == code ? AppColors.accentMint : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(code.toUpperCase(),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: locale.code == code ? AppColors.accentMintText : AppColors.textSecondary,
                    )),
              ),
            ),
        ],
      ),
    );
  }
}
