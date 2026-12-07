import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthly_mobile/api/api_client.dart';
import 'package:healthly_mobile/api/models.dart';
import 'package:healthly_mobile/l10n/strings.dart';
import 'package:healthly_mobile/utils/format.dart';
import 'package:healthly_mobile/utils/validators.dart';

void main() {
  final s = S.forCode('en');

  group('ParsedRange', () {
    test('a-b', () {
      final r = ParsedRange.tryParse('3.9-5.6')!;
      expect(r.min, 3.9);
      expect(r.max, 5.6);
    });
    test('with spaces and comma', () {
      final r = ParsedRange.tryParse('12,0 - 15,5')!;
      expect(r.min, 12.0);
      expect(r.max, 15.5);
    });
    test('upper bound only', () {
      final r = ParsedRange.tryParse('<5.2')!;
      expect(r.min, isNull);
      expect(r.max, 5.2);
    });
    test('lower bound only', () {
      final r = ParsedRange.tryParse('≥ 1.0')!;
      expect(r.min, 1.0);
      expect(r.max, isNull);
    });
    test('not numeric', () {
      expect(ParsedRange.tryParse('negative'), isNull);
      expect(ParsedRange.tryParse(''), isNull);
    });
  });

  group('Validators', () {
    test('email', () {
      expect(Validators.email('', s), s.emailRequired);
      expect(Validators.email('abc', s), s.emailInvalid);
      expect(Validators.email(' patient@healthly.com ', s), isNull);
    });
    test('phone needs exactly 10 digits', () {
      expect(Validators.phoneDigits('', s), s.phoneRequired);
      expect(Validators.phoneDigits('532123456', s), s.phoneDigits);
      expect(Validators.phoneDigits('5321234567', s), isNull);
    });
    test('age 18+', () {
      final today = DateTime(2026, 11, 24);
      expect(Validators.dateOfBirth(DateTime(2008, 11, 25), s, today: today), s.dateTooYoung);
      expect(Validators.dateOfBirth(DateTime(2008, 11, 24), s, today: today), isNull);
      expect(Validators.dateOfBirth(null, s, today: today), s.dateRequired);
    });
  });

  test('register request uses API field names and ISO date', () {
    final json = RegisterRequest(
      email: 'a@b.com',
      password: 'Passw0rd!',
      firstName: 'Ayse',
      lastName: 'Yilmaz',
      phoneNumber: '+905321234567',
      dateOfBirth: DateTime(1990, 5, 4),
      gender: 'Female',
      city: 'Ankara',
      accessCode: '',
      marketingOptIn: false,
      acceptTerms: true,
      acceptMedicalAuthorization: true,
    ).toJson();
    expect(json['dateOfBirth'], '1990-05-04');
    expect(json['accessCode'], isNull);
    expect(json['acceptMedicalAuthorization'], isTrue);
  });

  test('ApiException reads ProblemDetails', () {
    final options = RequestOptions(path: '/api/auth/register');
    final validation = ApiException.fromDio(DioException(
      requestOptions: options,
      response: Response(requestOptions: options, statusCode: 400, data: {
        'title': 'One or more validation errors occurred.',
        'status': 400,
        'errors': {
          'PhoneNumber': ['Enter a Turkish number'],
        },
      }),
    ));
    expect(validation.fieldErrors['phonenumber'], 'Enter a Turkish number');
    expect(validation.message('x'), 'Enter a Turkish number');

    final notFound = ApiException.fromDio(DioException(
      requestOptions: options,
      response: Response(requestOptions: options, statusCode: 401, data: {'detail': 'Invalid email or password'}),
    ));
    expect(notFound.message('x'), 'Invalid email or password');

    final offline = ApiException.fromDio(DioException(requestOptions: options));
    expect(offline.isNetwork, isTrue);
  });

  test('report parsing', () {
    final report = HealthReport.fromJson({
      'user': {'id': 31, 'email': 'patient@healthly.com', 'fullName': 'Elif Kaya', 'role': 'Patient', 'patientCode': 'HL-7K3P9Q'},
      'documentsCount': 7,
      'resultsCount': 18,
      'abnormalCount': 1,
      'lastUploadDate': '2026-10-20T09:00:00Z',
      'indicators': [
        {
          'testName': 'Cholesterol',
          'latestValue': '4.9',
          'unit': 'mmol/L',
          'referenceRange': '<5.2',
          'isAbnormal': false,
          'isCritical': false,
          'measuredAt': '2026-10-02T09:00:00Z',
          'measurementsCount': 4,
          'documentId': 19,
        },
      ],
    });
    expect(report.user.firstName, 'Elif');
    expect(report.user.patientCode, 'HL-7K3P9Q');
    expect(report.indicators.single.testName, 'Cholesterol');
  });

  test('analysis parsing: uncertain values and draft state', () {
    final analysis = DocumentAnalysis.fromJson({
      'documentId': 33,
      'indicators': [
        {'testName': 'Glucose', 'value': '6.2', 'unit': 'mmol/L', 'referenceRange': '3.9-5.6', 'isAbnormal': true,
          'isCritical': false, 'category': 'Biochemistry', 'doctorSpecialty': 'Endocrinologist', 'confidence': 0.94},
        {'testName': 'Potassium', 'value': '7а', 'unit': 'mmol/L', 'referenceRange': '3.5-5.1', 'isAbnormal': null,
          'isCritical': false, 'confidence': 0.3},
      ],
      'abnormalCount': 1,
      'criticalCount': 0,
      'summary': 'Summary',
      'recommendations': ['Repeat the test'],
      'suggestedSpecialists': ['Endocrinologist'],
      'anonymizedText': '...',
      'model': 'mock-ai-v1',
      'isMock': true,
      'analyzedAt': '2026-10-23T01:35:10Z',
      'confirmedAt': null,
      'patientDataNote': null,
      'disclaimer': 'Not a diagnosis.',
    });
    expect(analysis.isConfirmed, isFalse);
    expect(analysis.indicators[0].needsCheck, isFalse);
    expect(analysis.indicators[1].needsCheck, isTrue);
    expect(analysis.indicators[1].isAbnormal, isNull);
  });

  test('confirm row drops empty unit and range', () {
    final json = const ConfirmedIndicator(testName: 'Glucose', value: '5.0', unit: '', referenceRange: '').toJson();
    expect(json['unit'], isNull);
    expect(json['referenceRange'], isNull);
  });

  test('document details count results', () {
    final details = DocumentDetails.fromJson({
      'id': 19, 'userId': 31, 'originalFileName': 'a.pdf', 'contentType': 'application/pdf', 'fileSizeBytes': 629,
      'uploadDate': '2026-10-20T09:00:00Z', 'status': 'Completed',
      'results': [
        {'id': 1, 'medicalDocumentId': 19, 'testName': 'Glucose', 'value': '6.0', 'unit': 'mmol/L',
          'referenceRange': '3.9-5.6', 'isAbnormal': true, 'isCritical': false},
      ],
    });
    expect(details.document.isPdf, isTrue);
    expect(details.document.abnormalCount, 1);
  });

  test('trend parsing keeps null bounds', () {
    final t = IndicatorTrend.fromJson({
      'testName': 'Cholesterol', 'unit': 'mmol/L', 'referenceRange': '<5.2', 'referenceMin': null, 'referenceMax': 5.2,
      'points': [
        {'documentId': 16, 'measuredAt': '2026-01-15T09:00:00Z', 'value': 6.4, 'isAbnormal': true, 'isCritical': false},
        {'documentId': 17, 'measuredAt': '2026-04-10T09:00:00Z', 'value': 5, 'isAbnormal': false, 'isCritical': false},
      ],
    });
    expect(t.referenceMin, isNull);
    expect(t.referenceMax, 5.2);
    expect(t.points.last.value, 5.0);
  });

  test('chat reply parsing', () {
    final reply = ChatReply.fromJson({
      'userMessage': {'id': 41, 'role': 'user', 'content': 'I burned my hand', 'createdAt': '2026-11-20T09:00:00Z'},
      'assistantMessage': {'id': 42, 'role': 'assistant', 'content': 'Cool the burn…', 'createdAt': '2026-11-20T09:00:00.001Z'},
      'model': 'mock-chat-v1',
      'isMock': true,
      'disclaimer': 'Healthly AI can make mistakes.',
    });
    expect(reply.userMessage.isUser, isTrue);
    expect(reply.assistantMessage.isUser, isFalse);
    expect(reply.isMock, isTrue);
  });

  test('care connection parsing', () {
    final c = CareConnection.fromJson({
      'id': 3, 'providerType': 'Doctor', 'status': 'Accepted',
      'patient': {'id': 31, 'fullName': 'Elif Kaya', 'city': 'Istanbul', 'gender': 'Female', 'age': 34, 'patientCode': null},
      'provider': {'id': 40, 'name': 'Dr. Ayşe Demir', 'subtitle': 'Endocrinologist · Moda Medical Center', 'city': 'Istanbul', 'details': ''},
      'patientMessage': 'Thyroid check', 'providerNote': '',
      'requestedAt': '2026-11-20T09:12:00Z', 'respondedAt': '2026-11-20T09:20:00Z', 'confirmedAt': null, 'endedAt': null,
    });
    expect(c.isDoctor, isTrue);
    expect(c.isOpen, isTrue);
    expect(c.provider.id, 40);
    expect(CareStatus.isOpen('Ended'), isFalse);
  });
}
