import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_activity_portal/business/providers/activity_provider.dart';
import 'package:student_activity_portal/business/providers/student_provider.dart';
import 'package:student_activity_portal/data/datasources/remote/api_config.dart';
import 'package:student_activity_portal/data/models/activity.dart';
import 'package:student_activity_portal/data/models/registration.dart';
import 'package:student_activity_portal/main.dart';
import 'package:student_activity_portal/presentation/pages/activities/add_activity_page.dart';
import 'package:student_activity_portal/presentation/pages/students/add_student_page.dart';

void main() {
  test('ApiConfig resolves a valid baseUrl', () {
    expect(ApiConfig.baseUrl, isNotEmpty);
    expect(ApiConfig.baseUrl, contains(':5157/api'));
  });

  test('ActivityModel and RegistrationModel parse JSON', () {
    final activity = ActivityModel.fromJson({
      'activityId': 1,
      'categoryId': 2,
      'categoryName': 'Học thuật',
      'organizerId': 1,
      'activityName': 'Cuộc thi Lập trình ICPC',
      'startTime': '2026-12-10T08:00:00',
      'endTime': '2026-12-10T12:00:00',
      'registrationDeadline': '2026-12-08T23:59:00',
      'maxParticipants': 80,
      'currentParticipants': 12,
      'status': 'Published',
      'createdAt': '2026-12-03T10:00:00',
    });
    expect(activity.categoryName, 'Học thuật');
    expect(activity.currentParticipants, 12);

    final reg = RegistrationModel.fromJson({
      'registrationId': 10,
      'studentId': 1,
      'studentCode': '2024001',
      'studentName': 'Trần Minh Anh',
      'activityId': 1,
      'activityName': 'Cuộc thi Lập trình ICPC',
      'registeredAt': '2026-12-03T12:00:00',
      'status': 'Pending',
    });
    expect(reg.studentCode, '2024001');
    expect(reg.status, 'Pending');
  });

  testWidgets('MainNavigationPage displays Hoạt động and Sinh viên tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StudentActivityPortalApp());
    expect(find.text('Hoạt động'), findsOneWidget);
    expect(find.text('Sinh viên'), findsOneWidget);

    await tester.tap(find.text('Sinh viên'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Thêm sinh viên').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('AddStudentPage shows inline validation errors', (
    WidgetTester tester,
  ) async {
    final provider = StudentProvider();
    await tester.pumpWidget(
      MaterialApp(home: AddStudentPage(studentProvider: provider)),
    );

    await tester.enterText(find.byType(TextFormField).at(1), '123');
    await tester.pump();
    expect(find.text('Mật khẩu phải có ít nhất 8 ký tự'), findsOneWidget);
    expect(find.text('Vui lòng nhập email đúng định dạng'), findsNothing);
  });

  testWidgets('AddActivityPage supports edit mode', (
    WidgetTester tester,
  ) async {
    final provider = ActivityProvider();
    final activity = ActivityModel(
      activityId: 1,
      categoryId: 1,
      organizerId: 1,
      activityName: 'Hội thảo Flutter',
      startTime: DateTime(2026, 12, 10, 8),
      endTime: DateTime(2026, 12, 10, 11),
      registrationDeadline: DateTime(2026, 12, 8),
      maxParticipants: 50,
      status: 'Published',
      createdAt: DateTime(2026, 12, 1),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: AddActivityPage(activityProvider: provider, activity: activity),
      ),
    );
    expect(find.text('Cập nhật hoạt động'), findsOneWidget);
    expect(find.text('Hội thảo Flutter'), findsOneWidget);
  });
}
