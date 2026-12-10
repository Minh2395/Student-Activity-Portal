import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_activity_portal/business/providers/activity_provider.dart';
import 'package:student_activity_portal/business/providers/auth_provider.dart';
import 'package:student_activity_portal/data/datasources/local/db_helper.dart';
import 'package:student_activity_portal/data/models/activity.dart';
import 'package:student_activity_portal/data/models/user.dart';
import 'package:student_activity_portal/presentation/pages/activities/activity_category_page.dart';
import 'package:student_activity_portal/presentation/pages/activities/activity_detail_page.dart';
import 'package:student_activity_portal/presentation/pages/activities/registration_list_page.dart';

void main() {
  UserModel makeUser(String role) => UserModel(
        userId: role == 'Admin' ? 1 : 2,
        username: role == 'Admin' ? 'admin' : 'sv001',
        email: role == 'Admin' ? 'admin@portal.edu.vn' : 'sv001@student.edu.vn',
        fullName: role == 'Admin' ? 'Nguyễn Văn Quản Trị' : 'Trần Minh Anh',
        role: role,
        isActive: true,
        createdAt: DateTime(2026, 12, 3),
      );

  ActivityModel makePaidActivity({int id = 4}) => ActivityModel(
        activityId: id,
        categoryId: 2,
        categoryName: 'Tình nguyện & Cộng đồng',
        organizerId: 1,
        activityName: 'Ngày hội Hiến máu Nhân đạo',
        description: 'Hiến máu tình nguyện đợt 1 năm học mới',
        isCharged: true,
        startTime: DateTime(2026, 12, 17, 19),
        endTime: DateTime(2026, 12, 18, 0),
        registrationDeadline: DateTime(2026, 12, 15, 19),
        maxParticipants: 200,
        status: 'Published',
        createdAt: DateTime(2026, 12, 3),
      );

  setUp(() async {
    await DbHelper.instance.initInMemoryForTest();
  });

  tearDown(() async {
    AuthProvider.instance.setSessionForTest(null, null);
    await DbHelper.instance.closeForTest();
  });

  testWidgets('Student ActivityDetailPage hides admin controls, supports cancel & QR payment state', (
    WidgetTester tester,
  ) async {
    // UserId 2 -> StudentId 1, already registered for ActivityId 4 (RegistrationId 8, isPayed = 0)
    AuthProvider.instance.setSessionForTest(makeUser('Student'), 'local-2');

    final provider = ActivityProvider();

    await tester.pumpWidget(
      MaterialApp(
        home: ActivityDetailPage(
          activity: makePaidActivity(id: 4),
          activityProvider: provider,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Student should NOT see edit/delete, student search, or registration list
    expect(find.byTooltip('Edit Activity'), findsNothing);
    expect(find.byTooltip('Delete Activity'), findsNothing);
    expect(find.text('Search & Register Student'), findsNothing);
    expect(find.text('Registrations'), findsNothing);

    // Student IS registered & unpaid -> sees Cancel Registration + Pay via QR
    expect(find.text('Cancel Registration'), findsOneWidget);
    expect(find.text('Pay via QR'), findsOneWidget);

    // Tap Cancel Registration -> shows confirmation dialog -> confirm deletes from DB
    await tester.ensureVisible(find.text('Cancel Registration'));
    await tester.tap(find.text('Cancel Registration'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm Cancellation'), findsOneWidget);
    await tester.tap(find.text('Confirm Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Register & Pay via QR'), findsOneWidget);
    final db = await DbHelper.instance.database;
    final remaining = await db.query('Registrations', where: 'RegistrationId = 8');
    expect(remaining, isEmpty);

    provider.dispose();
  });

  testWidgets('Student ActivityDetailPage shows Paid when isPayed is true', (
    WidgetTester tester,
  ) async {
    AuthProvider.instance.setSessionForTest(makeUser('Student'), 'local-2');

    final db = await DbHelper.instance.database;
    await db.update('Registrations', {'isPayed': 1}, where: 'RegistrationId = 8');

    final provider = ActivityProvider();

    await tester.pumpWidget(
      MaterialApp(
        home: ActivityDetailPage(
          activity: makePaidActivity(id: 4),
          activityProvider: provider,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cancel Registration'), findsOneWidget);
    expect(find.text('Paid'), findsNWidgets(2));
    expect(find.text('Pay via QR'), findsNothing);

    provider.dispose();
  });

  testWidgets('Admin ActivityDetailPage hides student register button and shows payment status in list', (
    WidgetTester tester,
  ) async {
    AuthProvider.instance.setSessionForTest(makeUser('Admin'), 'local-1');

    final db = await DbHelper.instance.database;
    await db.update('Registrations', {'isPayed': 1}, where: 'RegistrationId = 8');

    final provider = ActivityProvider();

    await tester.pumpWidget(
      MaterialApp(
        home: ActivityDetailPage(
          activity: makePaidActivity(id: 4),
          activityProvider: provider,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Edit Activity'), findsOneWidget);
    expect(find.byTooltip('Delete Activity'), findsOneWidget);
    expect(find.text('Search & Register Student'), findsOneWidget);
    expect(find.text('Register'), findsNothing);
    expect(find.text('Register & Pay via QR'), findsNothing);
    expect(find.text('Registrations'), findsOneWidget);
    expect(find.textContaining('Paid'), findsWidgets);

    provider.dispose();
  });

  testWidgets('ActivityCategoryPage returns selected categoryId on tap', (
    WidgetTester tester,
  ) async {
    final provider = ActivityProvider();
    await provider.loadInitial();

    int? poppedCategoryId;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) => ElevatedButton(
            onPressed: () async {
              poppedCategoryId = await Navigator.push<int?>(
                ctx,
                MaterialPageRoute(
                  builder: (_) => ActivityCategoryPage(activityProvider: provider),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Văn hóa & Thể thao'));
    await tester.pumpAndSettle();

    expect(poppedCategoryId, 3);
    provider.dispose();
  });

  testWidgets('RegistrationListPage shows My Registrations for Student and navigates to ActivityDetailPage', (
    WidgetTester tester,
  ) async {
    AuthProvider.instance.setSessionForTest(makeUser('Student'), 'local-2');

    final provider = ActivityProvider();

    await tester.pumpWidget(
      MaterialApp(
        home: RegistrationListPage(activityProvider: provider),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Registrations'), findsOneWidget);
    expect(find.text('Ngày hội Hiến máu Nhân đạo'), findsOneWidget);

    await tester.tap(find.text('Ngày hội Hiến máu Nhân đạo'));
    await tester.pumpAndSettle();

    expect(find.text('Hiến máu tình nguyện đợt 1 năm học mới'), findsOneWidget);
    provider.dispose();
  });
}
