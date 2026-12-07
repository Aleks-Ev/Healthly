import '../l10n/strings.dart';

/// Проверки формы — те же правила, что у API (HealthlyApi/Dtos/AuthDtos.cs, ProfileValidation.cs).
/// Сервер всё равно проверяет сам; здесь — чтобы показать ошибку сразу, без запроса.
class Validators {
  static final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? email(String value, S s) {
    final v = value.trim();
    if (v.isEmpty) return s.emailRequired;
    if (!_emailRe.hasMatch(v)) return s.emailInvalid;
    return null;
  }

  static String? newPassword(String value, S s) => value.length < 8 ? s.passwordShort : null;

  static String? required(String value, String message) => value.trim().isEmpty ? message : null;

  /// Телефон вводится без +90: ровно 10 цифр.
  static String? phoneDigits(String digits, S s) {
    if (digits.isEmpty) return s.phoneRequired;
    if (digits.length != 10) return s.phoneDigits;
    return null;
  }

  static String? dateOfBirth(DateTime? date, S s, {DateTime? today}) {
    if (date == null) return s.dateRequired;
    if (ageOn(date, today ?? DateTime.now()) < 18) return s.dateTooYoung;
    return null;
  }

  static int ageOn(DateTime birth, DateTime today) {
    var age = today.year - birth.year;
    if (today.month < birth.month || (today.month == birth.month && today.day < birth.day)) age--;
    return age;
  }
}
