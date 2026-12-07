import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/api_client.dart';

/// Счётчик непрочитанных уведомлений для колокольчика. Сервер push пока не шлёт —
/// опрашиваем дешёвый эндпоинт раз в минуту, как сайт.
class NotificationsController extends ChangeNotifier {
  NotificationsController(this._api);

  final ApiClient _api;
  Timer? _timer;
  int _unread = 0;

  int get unread => _unread;

  void start() {
    _timer?.cancel();
    refresh();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => refresh());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _unread = 0;
  }

  Future<void> refresh() async {
    try {
      final count = await _api.unreadNotificationsCount();
      if (count != _unread) {
        _unread = count;
        notifyListeners();
      }
    } on ApiException catch (_) {
      // нет сети — покажем старое значение
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
