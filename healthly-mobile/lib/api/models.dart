// Модели ответов API. Поля — как в DTO бэкенда (HealthlyApi/Dtos), JSON в camelCase.

double? _toDouble(Object? v) => v is num ? v.toDouble() : null;
DateTime? _toDate(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;

class User {
  final int id;
  final String email;
  final String fullName;
  final String role;
  final double? height;
  final double? weight;
  final String gender; // Female / Male / Other / '' (не указан)
  final String phoneNumber;
  final String? dateOfBirth; // "YYYY-MM-DD" — строкой, в локальное время не переводим
  final String city;
  final String? patientCode; // Healthly ID, только у пациентов

  const User({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.height,
    this.weight,
    this.gender = '',
    this.phoneNumber = '',
    this.dateOfBirth,
    this.city = '',
    this.patientCode,
  });

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'] as int,
        email: j['email'] as String? ?? '',
        fullName: j['fullName'] as String? ?? '',
        role: j['role'] as String? ?? 'Patient',
        height: _toDouble(j['height']),
        weight: _toDouble(j['weight']),
        gender: j['gender'] as String? ?? '',
        phoneNumber: j['phoneNumber'] as String? ?? '',
        dateOfBirth: j['dateOfBirth'] as String?,
        city: j['city'] as String? ?? '',
        patientCode: j['patientCode'] as String?,
      );
}

/// Ответ login / register / refresh / смены пароля.
class AuthResponse {
  final String token;
  final String refreshToken;
  final User user;

  const AuthResponse({required this.token, required this.refreshToken, required this.user});

  factory AuthResponse.fromJson(Map<String, dynamic> j) => AuthResponse(
        token: j['token'] as String,
        refreshToken: j['refreshToken'] as String,
        user: User.fromJson(j['user'] as Map<String, dynamic>),
      );
}

/// Тело POST /api/auth/register.
class RegisterRequest {
  final String email;
  final String password;
  final String firstName;
  final String lastName;
  final String phoneNumber; // "+90XXXXXXXXXX"
  final DateTime dateOfBirth;
  final String gender;
  final String city;
  final String? accessCode;
  final bool marketingOptIn;
  final bool acceptTerms;
  final bool acceptMedicalAuthorization;

  const RegisterRequest({
    required this.email,
    required this.password,
    required this.firstName,
    required this.lastName,
    required this.phoneNumber,
    required this.dateOfBirth,
    required this.gender,
    required this.city,
    this.accessCode,
    required this.marketingOptIn,
    required this.acceptTerms,
    required this.acceptMedicalAuthorization,
  });

  Map<String, dynamic> toJson() => {
        'email': email,
        'password': password,
        'firstName': firstName,
        'lastName': lastName,
        'phoneNumber': phoneNumber,
        'dateOfBirth': isoDate(dateOfBirth),
        'gender': gender,
        'city': city,
        'accessCode': (accessCode == null || accessCode!.isEmpty) ? null : accessCode,
        'marketingOptIn': marketingOptIn,
        'acceptTerms': acceptTerms,
        'acceptMedicalAuthorization': acceptMedicalAuthorization,
      };
}

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Последнее значение одного показателя — GET /api/users/{id}/report → indicators.
class ReportIndicator {
  final String testName;
  final String latestValue; // строка: "5.4" или "positive"
  final String unit;
  final String referenceRange;
  final bool isAbnormal;
  final bool isCritical;
  final DateTime? measuredAt;
  final int measurementsCount;
  final int documentId;

  const ReportIndicator({
    required this.testName,
    required this.latestValue,
    required this.unit,
    required this.referenceRange,
    required this.isAbnormal,
    required this.isCritical,
    required this.measuredAt,
    required this.measurementsCount,
    required this.documentId,
  });

  factory ReportIndicator.fromJson(Map<String, dynamic> j) => ReportIndicator(
        testName: j['testName'] as String? ?? '',
        latestValue: j['latestValue'] as String? ?? '',
        unit: j['unit'] as String? ?? '',
        referenceRange: j['referenceRange'] as String? ?? '',
        isAbnormal: j['isAbnormal'] as bool? ?? false,
        isCritical: j['isCritical'] as bool? ?? false,
        measuredAt: _toDate(j['measuredAt']),
        measurementsCount: j['measurementsCount'] as int? ?? 0,
        documentId: j['documentId'] as int? ?? 0,
      );
}

/// GET /api/users/{id}/report — данные главного экрана.
class HealthReport {
  final User user;
  final int documentsCount;
  final int resultsCount;
  final int abnormalCount;
  final DateTime? lastUploadDate;
  final List<ReportIndicator> indicators; // отклонения идут первыми (сортирует сервер)

  const HealthReport({
    required this.user,
    required this.documentsCount,
    required this.resultsCount,
    required this.abnormalCount,
    required this.lastUploadDate,
    required this.indicators,
  });

  factory HealthReport.fromJson(Map<String, dynamic> j) => HealthReport(
        user: User.fromJson(j['user'] as Map<String, dynamic>),
        documentsCount: j['documentsCount'] as int? ?? 0,
        resultsCount: j['resultsCount'] as int? ?? 0,
        abnormalCount: j['abnormalCount'] as int? ?? 0,
        lastUploadDate: _toDate(j['lastUploadDate']),
        indicators: (j['indicators'] as List? ?? const [])
            .map((e) => ReportIndicator.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

// ---------- Документы ----------

class DocumentStatus {
  static const pending = 'Pending';
  static const processing = 'Processing';
  static const completed = 'Completed';
  static const error = 'Error';
}

/// Документ в списке — GET /api/users/{id}/documents.
class MedicalDocument {
  final int id;
  final String originalFileName;
  final String contentType;
  final int fileSizeBytes;
  final DateTime? uploadDate;
  final String status;
  final int resultsCount;
  final int abnormalCount;

  const MedicalDocument({
    required this.id,
    required this.originalFileName,
    required this.contentType,
    required this.fileSizeBytes,
    required this.uploadDate,
    required this.status,
    this.resultsCount = 0,
    this.abnormalCount = 0,
  });

  bool get isPdf => contentType == 'application/pdf';

  factory MedicalDocument.fromJson(Map<String, dynamic> j) => MedicalDocument(
        id: j['id'] as int,
        originalFileName: j['originalFileName'] as String? ?? '',
        contentType: j['contentType'] as String? ?? '',
        fileSizeBytes: (j['fileSizeBytes'] as num?)?.toInt() ?? 0,
        uploadDate: _toDate(j['uploadDate']),
        status: j['status'] as String? ?? DocumentStatus.pending,
        resultsCount: j['resultsCount'] as int? ?? 0,
        abnormalCount: j['abnormalCount'] as int? ?? 0,
      );
}

/// Сохранённый показатель документа.
class TestResult {
  final int id;
  final String testName;
  final String value;
  final String unit;
  final String referenceRange;
  final bool isAbnormal;
  final bool isCritical;

  const TestResult({
    required this.id,
    required this.testName,
    required this.value,
    required this.unit,
    required this.referenceRange,
    required this.isAbnormal,
    required this.isCritical,
  });

  factory TestResult.fromJson(Map<String, dynamic> j) => TestResult(
        id: j['id'] as int,
        testName: j['testName'] as String? ?? '',
        value: j['value'] as String? ?? '',
        unit: j['unit'] as String? ?? '',
        referenceRange: j['referenceRange'] as String? ?? '',
        isAbnormal: j['isAbnormal'] as bool? ?? false,
        isCritical: j['isCritical'] as bool? ?? false,
      );
}

/// Документ с показателями — GET /api/documents/{id}, ответ загрузки и подтверждения анализа.
class DocumentDetails {
  final MedicalDocument document;
  final List<TestResult> results;

  const DocumentDetails({required this.document, required this.results});

  factory DocumentDetails.fromJson(Map<String, dynamic> j) {
    final results = (j['results'] as List? ?? const [])
        .map((e) => TestResult.fromJson(e as Map<String, dynamic>))
        .toList();
    final base = MedicalDocument.fromJson(j);
    return DocumentDetails(
      document: MedicalDocument(
        id: base.id,
        originalFileName: base.originalFileName,
        contentType: base.contentType,
        fileSizeBytes: base.fileSizeBytes,
        uploadDate: base.uploadDate,
        status: base.status,
        resultsCount: results.length,
        abnormalCount: results.where((r) => r.isAbnormal).length,
      ),
      results: results,
    );
  }
}

// ---------- AI-анализ ----------

/// Значение распознано неуверенно (confidence ≤ 0.4) — пользователь должен проверить его по бланку.
const uncertainConfidence = 0.4;

class AnalyzedIndicator {
  final String testName;
  final String value;
  final String unit;
  final String referenceRange;
  final bool? isAbnormal; // null — не удалось определить
  final bool isCritical;
  final String? category;
  final String? doctorSpecialty;
  final double confidence;

  const AnalyzedIndicator({
    required this.testName,
    required this.value,
    required this.unit,
    required this.referenceRange,
    required this.isAbnormal,
    required this.isCritical,
    this.category,
    this.doctorSpecialty,
    required this.confidence,
  });

  bool get needsCheck => confidence <= uncertainConfidence;

  factory AnalyzedIndicator.fromJson(Map<String, dynamic> j) => AnalyzedIndicator(
        testName: j['testName'] as String? ?? '',
        value: j['value'] as String? ?? '',
        unit: j['unit'] as String? ?? '',
        referenceRange: j['referenceRange'] as String? ?? '',
        isAbnormal: j['isAbnormal'] as bool?,
        isCritical: j['isCritical'] as bool? ?? false,
        category: j['category'] as String?,
        doctorSpecialty: j['doctorSpecialty'] as String?,
        confidence: _toDouble(j['confidence']) ?? 1,
      );
}

/// POST /api/documents/{id}/analyze, GET /api/documents/{id}/analysis.
class DocumentAnalysis {
  final int documentId;
  final List<AnalyzedIndicator> indicators;
  final int abnormalCount;
  final int criticalCount;
  final String summary;
  final List<String> recommendations;
  final List<String> suggestedSpecialists;
  final String model;
  final bool isMock;
  final DateTime? analyzedAt;
  final DateTime? confirmedAt; // null — черновик
  final String? patientDataNote;
  final String disclaimer;

  const DocumentAnalysis({
    required this.documentId,
    required this.indicators,
    required this.abnormalCount,
    required this.criticalCount,
    required this.summary,
    required this.recommendations,
    required this.suggestedSpecialists,
    required this.model,
    required this.isMock,
    required this.analyzedAt,
    required this.confirmedAt,
    required this.patientDataNote,
    required this.disclaimer,
  });

  bool get isConfirmed => confirmedAt != null;

  factory DocumentAnalysis.fromJson(Map<String, dynamic> j) => DocumentAnalysis(
        documentId: j['documentId'] as int,
        indicators: (j['indicators'] as List? ?? const [])
            .map((e) => AnalyzedIndicator.fromJson(e as Map<String, dynamic>))
            .toList(),
        abnormalCount: j['abnormalCount'] as int? ?? 0,
        criticalCount: j['criticalCount'] as int? ?? 0,
        summary: j['summary'] as String? ?? '',
        recommendations: (j['recommendations'] as List? ?? const []).map((e) => e.toString()).toList(),
        suggestedSpecialists: (j['suggestedSpecialists'] as List? ?? const []).map((e) => e.toString()).toList(),
        model: j['model'] as String? ?? '',
        isMock: j['isMock'] as bool? ?? false,
        analyzedAt: _toDate(j['analyzedAt']),
        confirmedAt: _toDate(j['confirmedAt']),
        patientDataNote: j['patientDataNote'] as String?,
        disclaimer: j['disclaimer'] as String? ?? '',
      );
}

/// Строка для POST /api/documents/{id}/analysis/confirm — после правок пользователя.
class ConfirmedIndicator {
  final String testName;
  final String value;
  final String? unit;
  final String? referenceRange;

  const ConfirmedIndicator({required this.testName, required this.value, this.unit, this.referenceRange});

  Map<String, dynamic> toJson() => {
        'testName': testName,
        'value': value,
        'unit': (unit == null || unit!.isEmpty) ? null : unit,
        'referenceRange': (referenceRange == null || referenceRange!.isEmpty) ? null : referenceRange,
      };
}

// ---------- Графики ----------

class TrendPoint {
  final int documentId;
  final DateTime measuredAt;
  final double value;
  final bool isAbnormal;
  final bool isCritical;

  const TrendPoint({
    required this.documentId,
    required this.measuredAt,
    required this.value,
    required this.isAbnormal,
    required this.isCritical,
  });

  factory TrendPoint.fromJson(Map<String, dynamic> j) => TrendPoint(
        documentId: j['documentId'] as int? ?? 0,
        measuredAt: _toDate(j['measuredAt']) ?? DateTime.now(),
        value: _toDouble(j['value']) ?? 0,
        isAbnormal: j['isAbnormal'] as bool? ?? false,
        isCritical: j['isCritical'] as bool? ?? false,
      );
}

/// GET /api/users/{id}/trends — история одного показателя (точки от старых к новым, только числа).
class IndicatorTrend {
  final String testName;
  final String unit;
  final String referenceRange;
  final double? referenceMin; // null — нижней границы нет
  final double? referenceMax;
  final List<TrendPoint> points;

  const IndicatorTrend({
    required this.testName,
    required this.unit,
    required this.referenceRange,
    required this.referenceMin,
    required this.referenceMax,
    required this.points,
  });

  factory IndicatorTrend.fromJson(Map<String, dynamic> j) => IndicatorTrend(
        testName: j['testName'] as String? ?? '',
        unit: j['unit'] as String? ?? '',
        referenceRange: j['referenceRange'] as String? ?? '',
        referenceMin: _toDouble(j['referenceMin']),
        referenceMax: _toDouble(j['referenceMax']),
        points: (j['points'] as List? ?? const [])
            .map((e) => TrendPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

// ---------- Чат Healthly AI ----------

class ChatMessage {
  final int id; // < 0 — ещё не сохранено (отправляется)
  final String role; // user / assistant
  final String content;
  final DateTime createdAt;

  const ChatMessage({required this.id, required this.role, required this.content, required this.createdAt});

  bool get isUser => role == 'user';

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as int? ?? 0,
        role: j['role'] as String? ?? 'assistant',
        content: j['content'] as String? ?? '',
        createdAt: _toDate(j['createdAt']) ?? DateTime.now(),
      );
}

/// GET /api/chat/messages — последние 100 сообщений, от старых к новым.
class ChatHistory {
  final List<ChatMessage> messages;
  final String disclaimer;

  const ChatHistory({required this.messages, required this.disclaimer});

  factory ChatHistory.fromJson(Map<String, dynamic> j) => ChatHistory(
        messages: (j['messages'] as List? ?? const [])
            .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
            .toList(),
        disclaimer: j['disclaimer'] as String? ?? '',
      );
}

/// POST /api/chat/messages — оба сохранённых сообщения.
class ChatReply {
  final ChatMessage userMessage;
  final ChatMessage assistantMessage;
  final String model;
  final bool isMock;
  final String disclaimer;

  const ChatReply({
    required this.userMessage,
    required this.assistantMessage,
    required this.model,
    required this.isMock,
    required this.disclaimer,
  });

  factory ChatReply.fromJson(Map<String, dynamic> j) => ChatReply(
        userMessage: ChatMessage.fromJson(j['userMessage'] as Map<String, dynamic>),
        assistantMessage: ChatMessage.fromJson(j['assistantMessage'] as Map<String, dynamic>),
        model: j['model'] as String? ?? '',
        isMock: j['isMock'] as bool? ?? false,
        disclaimer: j['disclaimer'] as String? ?? '',
      );
}

// ---------- Врачи и лаборатории (/api/care) ----------

class CareStatus {
  static const requested = 'Requested';
  static const accepted = 'Accepted'; // нужно решение пациента
  static const active = 'Active';
  static const declined = 'Declined';
  static const cancelled = 'Cancelled';
  static const ended = 'Ended';

  static bool isOpen(String s) => s == requested || s == accepted || s == active;
}

class DoctorSuggestion {
  final int id;
  final String fullName;
  final String specialty;
  final String workplace;
  final String city;
  final String bio;
  final String languages;
  final int patientCount;

  const DoctorSuggestion({
    required this.id,
    required this.fullName,
    required this.specialty,
    required this.workplace,
    required this.city,
    required this.bio,
    required this.languages,
    required this.patientCount,
  });

  factory DoctorSuggestion.fromJson(Map<String, dynamic> j) => DoctorSuggestion(
        id: j['id'] as int,
        fullName: j['fullName'] as String? ?? '',
        specialty: j['specialty'] as String? ?? '',
        workplace: j['workplace'] as String? ?? '',
        city: j['city'] as String? ?? '',
        bio: j['bio'] as String? ?? '',
        languages: j['languages'] as String? ?? '',
        patientCount: j['patientCount'] as int? ?? 0,
      );
}

class LaboratorySuggestion {
  final int id;
  final String name;
  final String city;
  final String address;
  final String description;
  final String openingHours;
  final String phone;
  final int patientCount;

  const LaboratorySuggestion({
    required this.id,
    required this.name,
    required this.city,
    required this.address,
    required this.description,
    required this.openingHours,
    required this.phone,
    required this.patientCount,
  });

  factory LaboratorySuggestion.fromJson(Map<String, dynamic> j) => LaboratorySuggestion(
        id: j['id'] as int,
        name: j['name'] as String? ?? '',
        city: j['city'] as String? ?? '',
        address: j['address'] as String? ?? '',
        description: j['description'] as String? ?? '',
        openingHours: j['openingHours'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        patientCount: j['patientCount'] as int? ?? 0,
      );
}

/// GET /api/care/suggestions?city= — сначала те, у кого меньше пациентов.
class CareSuggestions {
  final String city;
  final List<DoctorSuggestion> doctors;
  final List<LaboratorySuggestion> laboratories;

  const CareSuggestions({required this.city, required this.doctors, required this.laboratories});

  factory CareSuggestions.fromJson(Map<String, dynamic> j) => CareSuggestions(
        city: j['city'] as String? ?? '',
        doctors: (j['doctors'] as List? ?? const [])
            .map((e) => DoctorSuggestion.fromJson(e as Map<String, dynamic>))
            .toList(),
        laboratories: (j['laboratories'] as List? ?? const [])
            .map((e) => LaboratorySuggestion.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class CareProvider {
  final int id; // врач — id пользователя, лаборатория — id лаборатории
  final String name;
  final String subtitle; // «Endocrinologist · Moda Medical Center»
  final String city;
  final String details;

  const CareProvider({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.city,
    required this.details,
  });

  factory CareProvider.fromJson(Map<String, dynamic> j) => CareProvider(
        id: j['id'] as int? ?? 0,
        name: j['name'] as String? ?? '',
        subtitle: j['subtitle'] as String? ?? '',
        city: j['city'] as String? ?? '',
        details: j['details'] as String? ?? '',
      );
}

/// Связь пациента с врачом или лабораторией: Requested → Accepted → Active (или Declined / Cancelled / Ended).
class CareConnection {
  final int id;
  final String providerType; // Doctor | Laboratory
  final String status;
  final CareProvider provider;
  final String patientMessage;
  final String providerNote;
  final DateTime? requestedAt;
  final DateTime? respondedAt;
  final DateTime? confirmedAt;
  final DateTime? endedAt;

  const CareConnection({
    required this.id,
    required this.providerType,
    required this.status,
    required this.provider,
    required this.patientMessage,
    required this.providerNote,
    required this.requestedAt,
    required this.respondedAt,
    required this.confirmedAt,
    required this.endedAt,
  });

  bool get isDoctor => providerType == 'Doctor';
  bool get isOpen => CareStatus.isOpen(status);

  factory CareConnection.fromJson(Map<String, dynamic> j) => CareConnection(
        id: j['id'] as int,
        providerType: j['providerType'] as String? ?? 'Doctor',
        status: j['status'] as String? ?? CareStatus.requested,
        provider: CareProvider.fromJson(j['provider'] as Map<String, dynamic>? ?? const {}),
        patientMessage: j['patientMessage'] as String? ?? '',
        providerNote: j['providerNote'] as String? ?? '',
        requestedAt: _toDate(j['requestedAt']),
        respondedAt: _toDate(j['respondedAt']),
        confirmedAt: _toDate(j['confirmedAt']),
        endedAt: _toDate(j['endedAt']),
      );
}

// ---------- Уведомления ----------

class AppNotification {
  final int id;
  final String type; // CareRequestAccepted, CareRequestDeclined, …
  final String actorName;
  final String title; // готовый английский текст
  final String body;
  final String link; // путь сайта: /care, /lab…
  final int? careConnectionId;
  final DateTime? createdAt;
  final DateTime? readAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.actorName,
    required this.title,
    required this.body,
    required this.link,
    required this.careConnectionId,
    required this.createdAt,
    required this.readAt,
  });

  bool get isRead => readAt != null;

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as int,
        type: j['type'] as String? ?? '',
        actorName: j['actorName'] as String? ?? '',
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? '',
        link: j['link'] as String? ?? '',
        careConnectionId: j['careConnectionId'] as int?,
        createdAt: _toDate(j['createdAt']),
        readAt: _toDate(j['readAt']),
      );
}
