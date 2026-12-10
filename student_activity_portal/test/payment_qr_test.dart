import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:student_activity_portal/business/providers/activity_provider.dart';
import 'package:student_activity_portal/data/datasources/remote/api_client.dart';
import 'package:student_activity_portal/data/models/payment_receipt.dart';
import 'package:student_activity_portal/data/models/registration.dart';
import 'package:student_activity_portal/data/repositories/activity_category_repository.dart';
import 'package:student_activity_portal/data/repositories/activity_repository.dart';
import 'package:student_activity_portal/data/repositories/registration_repository.dart';
import 'package:student_activity_portal/presentation/pages/activities/payment_qr_page.dart';

void main() {
  http.Response utf8Json(Object data, int statusCode) {
    return http.Response.bytes(
      utf8.encode(jsonEncode(data)),
      statusCode,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  test('generateUniquePaymentCode produces unique non-empty codes', () {
    final codes = List.generate(20, (_) => generateUniquePaymentCode(42));
    expect(codes.toSet().length, 20);
    for (final code in codes) {
      expect(code, startsWith('HDCNTT-42-'));
    }
  });

  test('PaymentReceiptModel parses JSON correctly', () {
    final receipt = PaymentReceiptModel.fromJson({
      'registrationId': 12,
      'status': 'Pending',
      'isPayed': true,
      'paymentMethod': 'VietQR',
      'transactionCode': 'SIM-ABC123DEF456',
      'paidAt': '2026-12-09T12:00:00Z',
    });

    expect(receipt.registrationId, 12);
    expect(receipt.status, 'Pending');
    expect(receipt.isPayed, true);
    expect(receipt.paymentMethod, 'VietQR');
    expect(receipt.transactionCode, 'SIM-ABC123DEF456');
  });

  test('RegistrationRepository simulatePayment calls POST /registrations/{id}/pay', () async {
    final mockClient = MockClient((request) async {
      if (request.method == 'POST' && request.url.path.endsWith('/registrations/7/pay')) {
        return utf8Json({
          'registrationId': 7,
          'status': 'Pending',
          'isPayed': true,
          'paymentMethod': 'VietQR',
          'transactionCode': 'SIM-112233445566',
          'paidAt': '2026-12-09T12:30:00Z',
        }, 200);
      }
      return http.Response('Not Found', 404);
    });

    final repo = RegistrationRepository(
      apiClient: ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient),
    );
    final receipt = await repo.simulatePayment(7);

    expect(receipt.registrationId, 7);
    expect(receipt.status, 'Pending');
    expect(receipt.isPayed, true);
    expect(receipt.transactionCode, 'SIM-112233445566');
    repo.dispose();
  });

  testWidgets('PaymentQrPage displays Vietnamese QR UI and transitions to Thanh toán thành công', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async {
      if (request.method == 'POST' && request.url.path.endsWith('/registrations/5/pay')) {
        return utf8Json({
          'registrationId': 5,
          'status': 'Pending',
          'isPayed': true,
          'paymentMethod': 'VietQR',
          'transactionCode': 'SIM-998877665544',
          'paidAt': '2026-12-09T13:00:00Z',
        }, 200);
      }
      if (request.method == 'GET' && request.url.path.endsWith('/activities')) {
        return utf8Json([], 200);
      }
      return http.Response('Not Found', 404);
    });

    final apiClient = ApiClient(
      baseUrl: 'http://localhost:5157/api',
      client: mockClient,
    );
    final provider = ActivityProvider(
      categoryRepo: ActivityCategoryRepository(apiClient: apiClient),
      activityRepo: ActivityRepository(apiClient: apiClient),
      registrationRepo: RegistrationRepository(apiClient: apiClient),
    );

    final registration = RegistrationModel(
      registrationId: 5,
      studentId: 1,
      studentCode: '22110001',
      studentName: 'Nguyen Van An',
      activityId: 10,
      activityName: 'ICPC Contest',
      registeredAt: DateTime(2026, 12, 9),
      status: 'Pending',
      isPayed: false,
      isCharged: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PaymentQrPage(
          registration: registration,
          activityProvider: provider,
        ),
      ),
    );

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Pending Payment'), findsOneWidget);
    expect(find.text('Simulate Payment'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simulate Payment'));
    await tester.pumpAndSettle();

    expect(find.text('Payment Successful'), findsOneWidget);
    expect(find.text('SIM-998877665544'), findsOneWidget);
    expect(find.text('VietQR'), findsOneWidget);
  });
}
