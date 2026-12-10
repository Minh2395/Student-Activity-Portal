import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_activity_portal/business/providers/activity_provider.dart';
import 'package:student_activity_portal/business/providers/student_provider.dart';
import 'package:student_activity_portal/data/datasources/local/db_helper.dart';
import 'package:student_activity_portal/data/models/activity.dart';
import 'package:student_activity_portal/data/models/registration.dart';
import 'package:student_activity_portal/main.dart';
import 'package:student_activity_portal/presentation/pages/activities/add_activity_page.dart';
import 'package:student_activity_portal/presentation/pages/auth/login_page.dart';
import 'package:student_activity_portal/presentation/pages/students/add_student_page.dart';

void main() {
  test('DbHelper initializes in-memory SQLite with seed data', () async {
    await DbHelper.instance.initInMemoryForTest();
    final db = await DbHelper.instance.database;
    final users = await db.query('Users');
    final activities = await db.query('Activities');
    expect(users.length, 5);
    expect(activities.length, 5);
    await DbHelper.instance.closeForTest();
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

  testWidgets('StudentActivityPortalApp shows LoginPage when unauthenticated', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StudentActivityPortalApp());
    expect(find.byType(LoginPage), findsOneWidget);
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
    expect(find.text('Password must be at least 8 characters'), findsOneWidget);
    expect(find.text('Please enter a valid email'), findsNothing);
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
    expect(find.text('Update Activity'), findsOneWidget);
    expect(find.text('Hội thảo Flutter'), findsOneWidget);
  });
}
