// Типы, повторяющие DTO бэкенда (HealthlyApi/Dtos). Меняются вместе с API.

// LabStaff — сотрудник лаборатории-партнёра: загружает бланки пациентов и подтверждает анализ (рабочее место /lab)
export type Role = 'Patient' | 'Doctor' | 'Admin' | 'LabStaff';
export const ROLES: Role[] = ['Patient', 'Doctor', 'Admin', 'LabStaff'];

export type DocumentStatus = 'Pending' | 'Processing' | 'Completed' | 'Error';
export const DOCUMENT_STATUSES: DocumentStatus[] = ['Pending', 'Processing', 'Completed', 'Error'];

export interface User {
  id: number;
  email: string;
  fullName: string;
  role: Role;
  height: number | null;
  weight: number | null;
  gender: string;
  phoneNumber: string;
  dateOfBirth: string | null; // "YYYY-MM-DD"
  city: string;
  createdAt: string;
  // Healthly ID пациента ("HL-7K3P9Q"): называет в лаборатории или показывает QR-код; null — не пациент
  patientCode: string | null;
  // Для LabStaff — лаборатория сотрудника
  laboratoryId: number | null;
  laboratoryName: string | null;
  // Профиль врача — пустые строки у других ролей
  specialty: string;
  workplace: string;
  bio: string;
  languages: string;
  acceptingPatients: boolean;
  // false — пользователь ещё не перешёл по ссылке из письма (на сайте показывается напоминание)
  emailConfirmed: boolean;
}

// Ответ входа, регистрации и POST /api/auth/refresh
export interface AuthResponse {
  token: string; // access-токен (JWT), живёт 15 минут
  expiresAt: string;
  // Для POST /api/auth/refresh, живёт 30 дней; после обмена старый не действует.
  // Веб-клиент получает его в httpOnly-cookie, поэтому здесь null (мобильные клиенты — строку)
  refreshToken: string | null;
  refreshTokenExpiresAt: string;
  user: User;
}

export type Gender = 'Female' | 'Male' | 'Other';
export const GENDERS: Gender[] = ['Female', 'Male', 'Other'];

// Города Турции для сдачи анализов (TestingCities на бэкенде)
export const TESTING_CITIES = ['Istanbul', 'Ankara', 'Izmir', 'Antalya', 'Bursa', 'Adana', 'Gaziantep', 'Konya'] as const;
export type TestingCity = (typeof TESTING_CITIES)[number];

export interface RegisterRequest {
  email: string;
  firstName: string;
  lastName: string;
  password: string;
  phoneNumber: string; // "+90 532 123 45 67"
  dateOfBirth: string; // "YYYY-MM-DD"
  gender: Gender;
  city: TestingCity;
  accessCode?: string | null;
  marketingOptIn: boolean;
  acceptTerms: boolean;
  acceptMedicalAuthorization: boolean;
}

// PUT /api/auth/me/password
// Восстановление пароля и подтверждение e-mail: токен приходит в ссылке из письма
export interface ResetPasswordRequest {
  token: string;
  newPassword: string;
}

export interface ChangePasswordRequest {
  currentPassword: string;
  newPassword: string;
}

export interface LoginRequest {
  email: string;
  password: string;
}

export interface CreateUserRequest {
  email: string;
  fullName: string;
  password: string;
  height?: number | null;
  weight?: number | null;
  gender?: string | null;
  // Для пациента обязательны dateOfBirth и gender: по ним выбираются нормы анализов
  phoneNumber?: string | null; // +90 и 10 цифр
  dateOfBirth?: string | null; // "YYYY-MM-DD", возраст 18–120
  city?: string | null;
  role: Role;
  // Обязательна для LabStaff
  laboratoryId?: number | null;
  // Профиль врача (виден пациентам при выборе врача); null — не менять
  specialty?: string | null;
  workplace?: string | null;
  bio?: string | null;
  languages?: string | null;
  acceptingPatients?: boolean | null;
}

// role и password отправляет только Admin; null — не менять
export interface UpdateUserRequest {
  email: string;
  fullName: string;
  height?: number | null;
  weight?: number | null;
  gender?: string | null;
  // null — не менять; "" у телефона и города — очистить
  phoneNumber?: string | null;
  dateOfBirth?: string | null;
  city?: string | null;
  role?: Role | null;
  password?: string | null;
  // Только Admin; для LabStaff обязательна
  laboratoryId?: number | null;
  // Профиль врача (виден пациентам при выборе врача); null — не менять
  specialty?: string | null;
  workplace?: string | null;
  bio?: string | null;
  languages?: string | null;
  acceptingPatients?: boolean | null;
}

export interface MedicalDocument {
  id: number;
  userId: number;
  originalFileName: string;
  contentType: string;
  fileSizeBytes: number;
  uploadDate: string;
  status: DocumentStatus;
  resultsCount: number;
  abnormalCount: number;
}

export interface TestResult {
  id: number;
  medicalDocumentId: number;
  testName: string;
  value: string;
  unit: string;
  referenceRange: string;
  isAbnormal: boolean;
  // за критическим порогом справочника норм — срочно к врачу (красная подсветка)
  isCritical: boolean;
}

export interface MedicalDocumentDetails extends Omit<MedicalDocument, 'resultsCount' | 'abnormalCount'> {
  results: TestResult[];
}

// POST /api/documents/{id}/analyze — ИИ-анализ документа (DocumentAnalysisResponse на бэкенде)
export interface AnalyzedIndicator {
  testName: string;
  value: string;
  unit: string;
  referenceRange: string;
  // null — не удалось определить или значение похоже на ошибку распознавания (тогда confidence ≤ 0.4)
  isAbnormal: boolean | null;
  // за критическим порогом: опасно, нужен врач срочно (всегда и isAbnormal = true)
  isCritical: boolean;
  category: string | null;
  doctorSpecialty: string | null;
  confidence: number;
}

export interface DocumentAnalysis {
  documentId: number;
  indicators: AnalyzedIndicator[];
  abnormalCount: number;
  criticalCount: number;
  summary: string;
  recommendations: string[];
  suggestedSpecialists: string[];
  anonymizedText: string;
  model: string;
  isMock: boolean;
  analyzedAt: string;
  // null — черновик; иначе показатели подтверждены человеком и сохранены в историю
  confirmedAt: string | null;
  // в профиле нет даты рождения/пола — нормы по возрасту/полу применены не ко всем показателям
  patientDataNote: string | null;
  disclaimer: string;
}

// POST /api/documents/{id}/analysis/confirm — показатели, сверенные с бланком; заменяют все показатели документа
export interface ConfirmedIndicator {
  testName: string;
  value: string;
  unit?: string | null;
  referenceRange?: string | null;
}

export interface ConfirmAnalysisRequest {
  indicators: ConfirmedIndicator[];
}

// Значение ниже этой уверенности распознавания нужно сверить с бланком (DocumentAnalysisService.UncertainConfidence)
export const UNCERTAIN_CONFIDENCE = 0.4;

// isAbnormal = null — сервер определит по referenceRange
export interface TestResultRequest {
  testName: string;
  value: string;
  unit?: string | null;
  referenceRange?: string | null;
  isAbnormal?: boolean | null;
}

export interface ReportIndicator {
  testName: string;
  latestValue: string;
  unit: string;
  referenceRange: string;
  isAbnormal: boolean;
  isCritical: boolean;
  measuredAt: string;
  measurementsCount: number;
  documentId: number;
  // «Что это и зачем» простыми словами (из справочника норм); пустая строка — показателя нет в справочнике
  description: string;
}

export interface UserReport {
  user: User;
  documentsCount: number;
  resultsCount: number;
  abnormalCount: number;
  lastUploadDate: string | null;
  indicators: ReportIndicator[];
}

// GET /api/users/{id}/trends — только числовые значения, точки по возрастанию даты
export interface TrendPoint {
  documentId: number;
  measuredAt: string;
  value: number;
  isAbnormal: boolean;
  isCritical: boolean;
}

export interface IndicatorTrend {
  testName: string;
  unit: string;
  referenceRange: string;
  referenceMin: number | null;
  referenceMax: number | null;
  points: TrendPoint[];
  description: string;
}

// --- Лаборатории и рабочее место сотрудника (LabStaff) ---

export interface Laboratory {
  id: number;
  name: string;
  city: string;
  address: string;
  staffCount: number;
  // Для пациентов, выбирающих лабораторию
  description: string;
  openingHours: string;
  phone: string;
  acceptingPatients: boolean;
  patientCount: number; // пациентов с активной связью
}

export interface LaboratoryRequest {
  name: string;
  city: string;
  address?: string | null;
  description?: string | null;
  openingHours?: string | null;
  phone?: string | null; // +90 и 10 цифр
  acceptingPatients: boolean;
}

// GET /api/lab/patients/{code} — только то, что нужно, чтобы убедиться, что это тот самый пациент
export interface LabPatient {
  id: number;
  patientCode: string;
  fullName: string;
  dateOfBirth: string | null;
  gender: string;
}

export type LabAnalysisStatus = 'NotAnalyzed' | 'Draft' | 'Confirmed';

// GET /api/lab/documents — очередь лаборатории
export interface LabDocument {
  id: number;
  patientId: number;
  patientName: string;
  patientCode: string;
  originalFileName: string;
  uploadDate: string;
  uploadedBy: string;
  analysisStatus: LabAnalysisStatus;
  resultsCount: number;
  criticalCount: number;
}

// GET /api/documents/{id}/history — журнал действий с документом
export interface AuditEvent {
  at: string;
  userName: string;
  userRole: string;
  laboratoryName: string | null;
  action: 'PatientLookedUp' | 'DocumentUploaded' | 'DocumentAnalyzed' | 'AnalysisConfirmed' | 'DocumentDeleted';
  details: string;
}

// --- Справочник норм (GET /api/reference-values, Doctor/Admin, только чтение) ---

export type ReferenceSex = 'Any' | 'Female' | 'Male';

export interface ReferenceValue {
  id: number;
  metricName: string;
  aliases: string[];
  sex: ReferenceSex;
  ageFrom: number | null;
  ageTo: number | null;
  minNormal: number | null;
  maxNormal: number | null;
  criticalLow: number | null;
  criticalHigh: number | null;
  unit: string;
  category: string;
  doctorSpecialty: string;
  source: string;
  description: string;
  // false — черновик: медсоветник ещё не проверил строку
  isReviewed: boolean;
  reviewedBy: string | null;
  reviewedAt: string | null;
}

// --- Команда здоровья: связи пациент ↔ врач / лаборатория (/api/care) ---

export type CareProviderType = 'Doctor' | 'Laboratory';
// Requested → Accepted (врач/лаборатория приняли) → Active (пациент поделился); Declined / Cancelled / Ended — закрыты
export type CareConnectionStatus = 'Requested' | 'Accepted' | 'Active' | 'Declined' | 'Cancelled' | 'Ended';

export interface DoctorSuggestion {
  id: number;
  fullName: string;
  specialty: string;
  workplace: string;
  city: string;
  bio: string;
  languages: string;
  patientCount: number;
}

export interface LaboratorySuggestion {
  id: number;
  name: string;
  city: string;
  address: string;
  description: string;
  openingHours: string;
  phone: string;
  patientCount: number;
}

// Списки уже отсортированы API: сначала менее загруженные
export interface CareSuggestions {
  city: string;
  doctors: DoctorSuggestion[];
  laboratories: LaboratorySuggestion[];
}

export interface CarePatient {
  id: number;
  fullName: string;
  city: string;
  gender: string;
  age: number | null;
  patientCode: string | null; // только при активной связи
}

export interface CareProvider {
  id: number;
  name: string;
  subtitle: string; // врач: «специальность · место работы»; лаборатория: адрес
  city: string;
  details: string;  // о себе / описание лаборатории
}

export interface CareConnection {
  id: number;
  providerType: CareProviderType;
  status: CareConnectionStatus;
  patient: CarePatient;
  provider: CareProvider;
  patientMessage: string;
  providerNote: string;
  requestedAt: string;
  respondedAt: string | null;
  confirmedAt: string | null;
  endedAt: string | null;
}

export interface CreateCareConnectionRequest {
  doctorId?: number | null;
  laboratoryId?: number | null;
  message?: string | null;
}

export type NotificationType =
  | 'CareRequestReceived'
  | 'CareRequestAccepted'
  | 'CareRequestDeclined'
  | 'CareSharingConfirmed'
  | 'CareConnectionEnded';

export interface AppNotification {
  id: number;
  type: NotificationType | string;
  actorName: string;
  title: string; // готовый текст на английском
  body: string;
  link: string;  // путь на сайте: "/care", "/lab", "/admin/users/12"
  careConnectionId: number | null;
  createdAt: string;
  readAt: string | null;
}

// --- ИИ-чат «Healthly AI» (/api/chat/messages) ---

export type ChatRole = 'user' | 'assistant';

export interface ChatMessage {
  id: number;
  role: ChatRole;
  content: string;
  createdAt: string;
}

export interface ChatHistory {
  messages: ChatMessage[];
  disclaimer: string; // английский текст для показа под ответами (сайт показывает перевод из словаря)
}

export interface ChatReply {
  userMessage: ChatMessage;
  assistantMessage: ChatMessage;
  model: string;    // "gemini:…", "groq:…", "mock-chat-v1"
  isMock: boolean;  // нет ключей ИИ — ответ заглушки
  disclaimer: string;
}
