import 'package:flutter/material.dart';

import '../api/token_storage.dart';
import '../l10n/strings.dart';

/// Язык интерфейса: английский или турецкий (как на сайте). По умолчанию — язык телефона.
class LocaleController extends ChangeNotifier {
  LocaleController(this._storage);

  final TokenStorage _storage;
  static const supported = ['en', 'tr'];

  String _code = 'en';
  String get code => _code;
  Locale get locale => Locale(_code);
  S get strings => S.forCode(_code);

  Future<void> load() async {
    final saved = await _storage.readSetting('language');
    final system = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    _code = supported.contains(saved) ? saved! : (supported.contains(system) ? system : 'en');
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    if (!supported.contains(code) || code == _code) return;
    _code = code;
    notifyListeners();
    await _storage.writeSetting('language', code);
  }
}
