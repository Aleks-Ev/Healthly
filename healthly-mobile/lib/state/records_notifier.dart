import 'package:flutter/foundation.dart';

/// Сигнал «медицинские данные изменились» (загрузили / удалили документ, подтвердили анализ).
/// Главный экран и список документов подписаны на него и перезагружают данные.
class RecordsNotifier extends ChangeNotifier {
  void changed() => notifyListeners();
}
