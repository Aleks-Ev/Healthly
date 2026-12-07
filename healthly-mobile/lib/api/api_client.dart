import 'package:dio/dio.dart';

import '../config.dart';
import 'models.dart';
import 'token_storage.dart';

/// Ошибка API в удобном для экрана виде (сервер отвечает ProblemDetails — MOBILE_HANDOFF.md §6).
class ApiException implements Exception {
  final int? statusCode; // null — сеть недоступна / таймаут
  final String? detail; // текст для пользователя (англ.)
  final Map<String, String> fieldErrors; // ключи в нижнем регистре: email, phonenumber, dateofbirth…

  const ApiException({this.statusCode, this.detail, this.fieldErrors = const {}});

  bool get isNetwork => statusCode == null;

  /// Правило из инструкции: detail → первая ошибка поля → title.
  String message(String fallback) => detail ?? (fieldErrors.isNotEmpty ? fieldErrors.values.first : fallback);

  factory ApiException.fromDio(DioException e) {
    final response = e.response;
    if (response == null) return const ApiException();

    final data = response.data;
    String? detail;
    final fields = <String, String>{};
    if (data is Map) {
      if (data['detail'] is String) detail = data['detail'] as String;
      final errors = data['errors'];
      if (errors is Map) {
        errors.forEach((key, value) {
          if (value is List && value.isNotEmpty) fields[key.toString().toLowerCase()] = value.first.toString();
        });
      }
      if (detail == null && fields.isEmpty && data['title'] is String) detail = data['title'] as String;
    }
    return ApiException(statusCode: response.statusCode, detail: detail, fieldErrors: fields);
  }

  @override
  String toString() => 'ApiException($statusCode, $detail, $fieldErrors)';
}

/// Единственное место, где приложение ходит в сеть.
/// Access-токен живёт 15 минут: при 401 один раз обновляем пару токенов и повторяем запрос.
class ApiClient {
  ApiClient({required this.storage, String? baseUrl})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl ?? AppConfig.apiUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 90), // AI-анализ может идти до минуты
        )) {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: _onRequest, onError: _onError));
  }

  final TokenStorage storage;
  final Dio _dio;

  /// Вызывается, когда сессия закончилась (refresh-токен недействителен) — приложение покажет вход.
  void Function()? onSessionExpired;

  static const _noRefreshPaths = {
    '/api/auth/login',
    '/api/auth/register',
    '/api/auth/refresh',
    '/api/auth/logout',
  };

  // Одно обновление на все запросы, получившие 401 одновременно: повторная отправка старого
  // refresh-токена сервер считает кражей и завершает все сессии пользователя.
  Future<bool?>? _refreshing;

  Future<void> _onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_noRefreshPaths.contains(options.path)) {
      final token = await storage.accessToken();
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  Future<void> _onError(DioException error, ErrorInterceptorHandler handler) async {
    final request = error.requestOptions;
    final refreshable = error.response?.statusCode == 401 && !_noRefreshPaths.contains(request.path);
    if (!refreshable) {
      handler.next(error);
      return;
    }

    final refreshed = request.extra['retried'] == true ? false : await _refreshTokens();
    if (refreshed == true && request.data is! FormData) {
      request.extra['retried'] = true;
      request.headers['Authorization'] = 'Bearer ${await storage.accessToken()}';
      try {
        final response = await _dio.fetch<dynamic>(request);
        handler.resolve(response);
      } on DioException catch (e) {
        handler.next(e);
      }
      return;
    }

    // false — refresh-токен недействителен: сессия окончена. null — нет сети: сессию не трогаем.
    if (refreshed == false) {
      await storage.clear();
      onSessionExpired?.call();
    }
    handler.next(error);
  }

  /// true — новая пара токенов сохранена; false — refresh-токен отклонён; null — сервер недоступен.
  Future<bool?> _refreshTokens() => _refreshing ??= () async {
        try {
          final refreshToken = await storage.refreshToken();
          if (refreshToken == null) return false;
          // Отдельный Dio без interceptors, чтобы 401 здесь не зациклился
          final plain = Dio(BaseOptions(baseUrl: _dio.options.baseUrl, contentType: Headers.jsonContentType));
          final res = await plain.post<Map<String, dynamic>>('/api/auth/refresh',
              data: {'refreshToken': refreshToken});
          final auth = AuthResponse.fromJson(res.data!);
          await storage.save(access: auth.token, refresh: auth.refreshToken);
          return true;
        } on DioException catch (e) {
          return e.response == null ? null : false;
        } catch (_) {
          return false;
        } finally {
          _refreshing = null;
        }
      }();

  /// Перед загрузкой файла: FormData нельзя отправить второй раз, поэтому обновляем токен заранее.
  Future<void> ensureFreshToken() async {
    try {
      await _dio.get<dynamic>('/api/auth/me');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<T> _call<T>(Future<Response<dynamic>> Function() send, T Function(dynamic data) parse) async {
    try {
      final res = await send();
      return parse(res.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  // ---------- Auth ----------

  Future<AuthResponse> login(String email, String password) async {
    final auth = await _call(
      () => _dio.post<dynamic>('/api/auth/login', data: {'email': email.trim(), 'password': password}),
      (d) => AuthResponse.fromJson(d as Map<String, dynamic>),
    );
    await storage.save(access: auth.token, refresh: auth.refreshToken);
    return auth;
  }

  Future<AuthResponse> register(RegisterRequest request) async {
    final auth = await _call(
      () => _dio.post<dynamic>('/api/auth/register', data: request.toJson()),
      (d) => AuthResponse.fromJson(d as Map<String, dynamic>),
    );
    await storage.save(access: auth.token, refresh: auth.refreshToken);
    return auth;
  }

  Future<User> me() => _call(
        () => _dio.get<dynamic>('/api/auth/me'),
        (d) => User.fromJson(d as Map<String, dynamic>),
      );

  /// Всегда 204; токены на устройстве удаляем в любом случае, даже без сети.
  Future<void> logout() async {
    final refreshToken = await storage.refreshToken();
    await storage.clear();
    if (refreshToken == null) return;
    try {
      await _dio.post<dynamic>('/api/auth/logout', data: {'refreshToken': refreshToken});
    } on DioException catch (_) {
      // не важно: локально сессия уже закрыта
    }
  }

  // ---------- Health records ----------

  Future<HealthReport> report(int userId) => _call(
        () => _dio.get<dynamic>('/api/users/$userId/report'),
        (d) => HealthReport.fromJson(d as Map<String, dynamic>),
      );

  // ---------- Documents ----------

  Future<List<MedicalDocument>> documents(int userId) => _call(
        () => _dio.get<dynamic>('/api/users/$userId/documents'),
        (d) => (d as List).map((e) => MedicalDocument.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Future<DocumentDetails> document(int id) => _call(
        () => _dio.get<dynamic>('/api/documents/$id'),
        (d) => DocumentDetails.fromJson(d as Map<String, dynamic>),
      );

  /// multipart/form-data, одно поле `file`. Content-Type с boundary dio проставит сам.
  Future<DocumentDetails> uploadDocument(int userId, String filePath, String fileName,
      {void Function(int sent, int total)? onProgress}) async {
    // FormData нельзя отправить повторно после 401 — поэтому сначала убеждаемся, что токен свежий
    await ensureFreshToken();
    return _call(
      () async => _dio.post<dynamic>(
        '/api/users/$userId/documents',
        data: FormData.fromMap({'file': await MultipartFile.fromFile(filePath, filename: fileName)}),
        onSendProgress: onProgress,
      ),
      (d) => DocumentDetails.fromJson(d as Map<String, dynamic>),
    );
  }

  Future<void> deleteDocument(int id) => _call(() => _dio.delete<dynamic>('/api/documents/$id'), (_) {});

  /// Оригинал файла: нужен Bearer, поэтому качаем сами, а не открываем ссылку.
  Future<List<int>> downloadFile(int id) => _call(
        () => _dio.get<List<int>>('/api/documents/$id/file', options: Options(responseType: ResponseType.bytes)),
        (d) => d as List<int>,
      );

  // ---------- AI analysis ----------

  /// Повторный вызов без force отдаёт сохранённый черновик мгновенно; force — прочитать бланк заново.
  Future<DocumentAnalysis> analyze(int documentId, {bool force = false}) => _call(
        () => _dio.post<dynamic>('/api/documents/$documentId/analyze',
            queryParameters: force ? {'force': true} : null),
        (d) => DocumentAnalysis.fromJson(d as Map<String, dynamic>),
      );

  /// null — документ ещё не анализировали (404).
  Future<DocumentAnalysis?> analysis(int documentId) async {
    try {
      final res = await _dio.get<dynamic>('/api/documents/$documentId/analysis');
      return DocumentAnalysis.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ApiException.fromDio(e);
    }
  }

  Future<DocumentDetails> confirmAnalysis(int documentId, List<ConfirmedIndicator> indicators) => _call(
        () => _dio.post<dynamic>('/api/documents/$documentId/analysis/confirm',
            data: {'indicators': indicators.map((i) => i.toJson()).toList()}),
        (d) => DocumentDetails.fromJson(d as Map<String, dynamic>),
      );

  // ---------- Trends ----------

  Future<List<IndicatorTrend>> trends(int userId) => _call(
        () => _dio.get<dynamic>('/api/users/$userId/trends'),
        (d) => (d as List).map((e) => IndicatorTrend.fromJson(e as Map<String, dynamic>)).toList(),
      );

  // ---------- Chat ----------

  Future<ChatHistory> chatHistory() => _call(
        () => _dio.get<dynamic>('/api/chat/messages'),
        (d) => ChatHistory.fromJson(d as Map<String, dynamic>),
      );

  /// Ответ ИИ идёт 5–40 с (при переключении на запасную модель дольше) — ждём до 2 минут.
  Future<ChatReply> sendChatMessage(String content) => _call(
        () => _dio.post<dynamic>(
          '/api/chat/messages',
          data: {'content': content},
          options: Options(receiveTimeout: const Duration(seconds: 120)),
        ),
        (d) => ChatReply.fromJson(d as Map<String, dynamic>),
      );

  Future<void> clearChat() => _call(() => _dio.delete<dynamic>('/api/chat/messages'), (_) {});

  // ---------- Care team ----------

  /// city = null — город из профиля.
  Future<CareSuggestions> careSuggestions({String? city}) => _call(
        () => _dio.get<dynamic>('/api/care/suggestions', queryParameters: city == null ? null : {'city': city}),
        (d) => CareSuggestions.fromJson(d as Map<String, dynamic>),
      );

  Future<List<CareConnection>> careConnections() => _call(
        () => _dio.get<dynamic>('/api/care/connections'),
        (d) => (d as List).map((e) => CareConnection.fromJson(e as Map<String, dynamic>)).toList(),
      );

  /// Ровно одно из doctorId / laboratoryId. 409 — такой запрос уже есть.
  Future<CareConnection> requestCare({int? doctorId, int? laboratoryId, String? message}) => _call(
        () => _dio.post<dynamic>('/api/care/connections', data: {
          if (doctorId != null) 'doctorId': doctorId,
          if (laboratoryId != null) 'laboratoryId': laboratoryId,
          if (message != null && message.trim().isNotEmpty) 'message': message.trim(),
        }),
        (d) => CareConnection.fromJson(d as Map<String, dynamic>),
      );

  /// Accepted → Active: пациент разрешает доступ.
  Future<CareConnection> confirmCare(int id) => _call(
        () => _dio.post<dynamic>('/api/care/connections/$id/confirm'),
        (d) => CareConnection.fromJson(d as Map<String, dynamic>),
      );

  /// Отозвать запрос / отказаться / прекратить доступ.
  Future<CareConnection> endCare(int id) => _call(
        () => _dio.post<dynamic>('/api/care/connections/$id/end'),
        (d) => CareConnection.fromJson(d as Map<String, dynamic>),
      );

  // ---------- Notifications ----------

  Future<List<AppNotification>> notifications() => _call(
        () => _dio.get<dynamic>('/api/notifications'),
        (d) => (d as List).map((e) => AppNotification.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Future<int> unreadNotificationsCount() => _call(
        () => _dio.get<dynamic>('/api/notifications/unread-count'),
        (d) => (d as Map<String, dynamic>)['count'] as int? ?? 0,
      );

  Future<void> markNotificationRead(int id) =>
      _call(() => _dio.post<dynamic>('/api/notifications/$id/read'), (_) {});

  Future<void> markAllNotificationsRead() =>
      _call(() => _dio.post<dynamic>('/api/notifications/read-all'), (_) {});
}
