import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:student_activity_portal/business/providers/activity_provider.dart';
import 'package:student_activity_portal/data/datasources/local/db_helper.dart';
import 'package:student_activity_portal/data/models/payment_receipt.dart';
import 'package:student_activity_portal/data/models/registration.dart';
import 'package:student_activity_portal/data/repositories/registration_repository.dart';
import 'package:student_activity_portal/presentation/pages/activities/payment_qr_page.dart';

void main() {
  setUp(() async {
    await DbHelper.instance.initInMemoryForTest();
  });

  tearDown(() async {
    await DbHelper.instance.closeForTest();
  });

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

  test('RegistrationRepository simulatePayment updates isPayed = 1 in SQLite', () async {
    final repo = RegistrationRepository();
    // Seeded RegistrationId = 8 is StudentId = 1, ActivityId = 4 (IsCharged = 1)
    final receipt = await repo.simulatePayment(8);

    expect(receipt.registrationId, 8);
    expect(receipt.isPayed, true);
    expect(receipt.transactionCode, startsWith('SIM-'));

    final db = await DbHelper.instance.database;
    final rows = await db.query('Registrations', where: 'RegistrationId = 8');
    expect(rows.first['isPayed'], 1);
  });

  testWidgets('PaymentQrPage displays QR code and transitions to Payment Successful', (
    WidgetTester tester,
  ) async {
    final provider = ActivityProvider();
    final registration = RegistrationModel(
      registrationId: 8,
      studentId: 1,
      studentCode: '2024001',
      studentName: 'Trần Minh Anh',
      activityId: 4,
      activityName: 'Ngày hội Hiến máu Nhân đạo',
      registeredAt: DateTime(2026, 12, 10),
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
    expect(find.text('VietQR'), findsOneWidget);
    provider.dispose();
  });
}
