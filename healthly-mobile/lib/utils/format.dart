import '../l10n/strings.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// 14.05.1990 — так даты пишут и в Турции, и в России.
String formatDate(DateTime d) => '${_two(d.day)}.${_two(d.month)}.${d.year}';

/// «12 Jun» / «12 Haz»; год добавляется, если он не текущий.
String formatShortDate(DateTime d, S s, {DateTime? now}) {
  final base = '${d.day} ${s.monthsShort[d.month - 1]}';
  return d.year == (now ?? DateTime.now()).year ? base : '$base ${d.year}';
}

/// «Jan 26» — подписи оси времени на графике.
String formatMonthYear(DateTime d, S s) => '${s.monthsShort[d.month - 1]} ${(d.year % 100).toString().padLeft(2, '0')}';

/// "YYYY-MM-DD" → 14.05.1990 (без перевода часовых поясов — это дата, а не момент времени).
String formatIsoDate(String? iso) {
  if (iso == null || iso.length < 10) return '';
  final parts = iso.substring(0, 10).split('-');
  if (parts.length != 3) return iso;
  return '${parts[2]}.${parts[1]}.${parts[0]}';
}

/// Числа без лишних нулей: 165.0 → 165, 59.5 → 59.5.
String formatNumber(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

/// Нормальный диапазон, разобранный из строки referenceRange ("3.9-5.6", "<5.2", "≥ 1.0").
class ParsedRange {
  final double? min;
  final double? max;
  const ParsedRange(this.min, this.max);

  static final _num = RegExp(r'-?\d+(?:[.,]\d+)?');

  static double? _parse(String s) => double.tryParse(s.replaceAll(',', '.'));

  static ParsedRange? tryParse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    final numbers = _num.allMatches(text).map((m) => _parse(m.group(0)!)).whereType<double>().toList();
    if (numbers.isEmpty) return null;

    if (text.startsWith('<') || text.startsWith('≤')) return ParsedRange(null, numbers.first);
    if (text.startsWith('>') || text.startsWith('≥')) return ParsedRange(numbers.first, null);

    // "3.9-5.6" или "3.9 – 5.6": регулярка видит "-5.6" как отрицательное число — берём модуль
    if (numbers.length >= 2) {
      final a = numbers[0];
      final b = numbers[1].abs();
      return a <= b ? ParsedRange(a, b) : null;
    }
    return null;
  }
}

/// Значение показателя числом, если оно числовое ("5.4" → 5.4, "positive" → null).
double? parseValue(String value) => double.tryParse(value.trim().replaceAll(',', '.'));
