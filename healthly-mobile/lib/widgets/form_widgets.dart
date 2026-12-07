import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme.dart';

/// Подпись над полем, как в макете («Full Name», «Email»).
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500)),
      );
}

/// Текстовое поле с подписью сверху, подсказкой снизу и ошибкой (клиентской или с сервера).
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.error,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.obscure = false,
    this.suffix,
    this.prefix,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.onChanged,
    this.onSubmitted,
    this.maxLength,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final String? error;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscure;
  final Widget? suffix;
  final Widget? prefix;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          obscureText: obscure,
          inputFormatters: [
            ...?inputFormatters,
            if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
          ],
          textCapitalization: textCapitalization,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: GoogleFonts.inter(fontSize: 15, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            errorText: error,
            errorMaxLines: 3,
            suffixIcon: suffix,
            prefixIcon: prefix,
          ),
        ),
        if (helper != null && error == null)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 2),
            child: Text(helper!, style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
          ),
      ],
    );
  }
}

/// Поле-кнопка (дата рождения, город): выглядит как поле ввода, по нажатию открывает выбор.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
    this.error,
    this.icon = Icons.expand_more,
  });

  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback onTap;
  final String? error;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            isEmpty: value == null,
            decoration: InputDecoration(
              errorText: error,
              suffixIcon: Icon(icon, color: AppColors.textSecondary),
            ),
            child: Text(
              value ?? placeholder,
              style: GoogleFonts.inter(
                fontSize: 15,
                color: value == null ? AppColors.textMuted : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Чекбокс с длинным текстом (согласия при регистрации).
class ConsentTile extends StatelessWidget {
  const ConsentTile({
    super.key,
    required this.value,
    required this.onChanged,
    required this.text,
    this.error,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String text;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 28,
              height: 24,
              child: Checkbox(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
                activeColor: AppColors.accentGreen,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                side: BorderSide(color: error != null ? AppColors.critical : AppColors.accentSoft, width: 1.5),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: GoogleFonts.inter(fontSize: 13, height: 1.45, color: AppColors.textPrimary)),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(error!, style: GoogleFonts.inter(fontSize: 12, color: AppColors.critical)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Плашка внизу экранов входа: «🛡 Your health is personal. We keep it that way.»
class PrivacyTagline extends StatelessWidget {
  const PrivacyTagline(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.verified_user_outlined, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Flexible(
          child: Text(text,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 11.5, color: AppColors.textSecondary)),
        ),
      ],
    );
  }
}

/// Красная плашка с ошибкой над кнопкой отправки.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.criticalBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.critical, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: GoogleFonts.inter(fontSize: 13.5, height: 1.4, color: AppColors.critical)),
          ),
        ],
      ),
    );
  }
}
