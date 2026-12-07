/// Адрес API задаётся при запуске, код менять не нужно:
///
///   flutter run                                                  → эмулятор + локальный бэкенд (http://10.0.2.2:5097)
///   flutter run --dart-define=API_URL=http://192.168.1.152:5097  → телефон в той же Wi-Fi (IP компьютера)
///   flutter run --dart-define=API_URL=https://healthilyclub.com  → общий демо-сервер
///
/// См. MOBILE_HANDOFF.md §3 в репозитории бэкенда.
class AppConfig {
  static const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:5097');
}
