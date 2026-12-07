import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Access- и refresh-токены в зашифрованном хранилище (MOBILE_HANDOFF.md §4: не SharedPreferences).
class TokenStorage {
  static const _access = 'access_token';
  static const _refresh = 'refresh_token';

  final FlutterSecureStorage _storage;

  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));

  // Access-токен держим и в памяти, чтобы не читать хранилище на каждый запрос
  String? _cachedAccess;

  Future<String?> accessToken() async => _cachedAccess ??= await _storage.read(key: _access);
  Future<String?> refreshToken() => _storage.read(key: _refresh);

  Future<void> save({required String access, required String refresh}) async {
    _cachedAccess = access;
    await _storage.write(key: _access, value: access);
    await _storage.write(key: _refresh, value: refresh);
  }

  Future<void> clear() async {
    _cachedAccess = null;
    await _storage.delete(key: _access);
    await _storage.delete(key: _refresh);
  }

  Future<bool> hasSession() async => (await refreshToken()) != null;

  // Небольшие настройки (язык) — не секрет, но отдельный пакет ради одного ключа не нужен
  Future<String?> readSetting(String key) => _storage.read(key: 'setting_$key');
  Future<void> writeSetting(String key, String value) => _storage.write(key: 'setting_$key', value: value);
}
