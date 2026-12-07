import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../api/models.dart';

enum AuthStatus { unknown, signedOut, signedIn }

/// Сессия пользователя. Корень приложения показывает приветствие или главный экран по [status].
class AuthController extends ChangeNotifier {
  AuthController(this.api) {
    api.onSessionExpired = _onSessionExpired;
  }

  final ApiClient api;

  AuthStatus _status = AuthStatus.unknown;
  User? _user;

  AuthStatus get status => _status;
  User? get user => _user;

  /// При запуске: если токены сохранены — проверяем их через /api/auth/me
  /// (просроченный access-токен обновится сам через interceptor).
  Future<void> bootstrap() async {
    if (!await api.storage.hasSession()) {
      _set(AuthStatus.signedOut, null);
      return;
    }
    try {
      _set(AuthStatus.signedIn, await api.me());
    } on ApiException catch (e) {
      if (e.isNetwork) {
        // Нет сети — не выкидываем пользователя: главный экран покажет ошибку с кнопкой «Повторить»,
        // а профиль подтянется при следующем удачном запросе.
        _set(AuthStatus.signedIn, null);
      } else {
        await api.storage.clear();
        _set(AuthStatus.signedOut, null);
      }
    }
  }

  Future<void> login(String email, String password) async {
    final auth = await api.login(email, password);
    _set(AuthStatus.signedIn, auth.user);
  }

  Future<void> register(RegisterRequest request) async {
    final auth = await api.register(request);
    _set(AuthStatus.signedIn, auth.user);
  }

  /// Обновить профиль (например, из свежего отчёта или после редактирования).
  void updateUser(User user) {
    _user = user;
    notifyListeners();
  }

  Future<void> logout() async {
    await api.logout();
    _set(AuthStatus.signedOut, null);
  }

  void _onSessionExpired() {
    if (_status == AuthStatus.signedIn) _set(AuthStatus.signedOut, null);
  }

  void _set(AuthStatus status, User? user) {
    _status = status;
    _user = user;
    notifyListeners();
  }
}
