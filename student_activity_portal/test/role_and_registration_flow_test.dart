import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_activity_portal/business/providers/activity_provider.dart';
import 'package:student_activity_portal/business/providers/auth_provider.dart';
import 'package:student_activity_portal/data/datasources/remote/api_client.dart';
import 'package:student_activity_portal/data/models/activity.dart';
import 'package:student_activity_portal/data/models/user.dart';
import 'package:student_activity_portal/data/repositories/activity_category_repository.dart';
import 'package:student_activity_portal/data/repositories/activity_repository.dart';
import 'package:student_activity_portal/data/repositories/registration_repository.dart';
import 'package:student_activity_portal/presentation/pages/activities/activity_category_page.dart';
import 'package:student_activity_portal/presentation/pages/activities/activity_detail_page.dart';
import 'package:student_activity_portal/presentation/pages/activities/registration_list_page.dart';

void main() {
  http.Response utf8Json(Object data, int statusCode) {
    return http.Response.bytes(
      utf8.encode(jsonEncode(data)),
      statusCode,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  UserModel makeUser(String role) => UserModel(
        userId: role == 'Admin' ? 1 : 2,
        username: role.toLowerCase(),
        email: '${role.toLowerCase()}@portal.local',
        fullName: role == 'Admin' ? 'Admin' : 'Sinh Vien A',
        role: role,
        isActive: true,
        createdAt: DateTime(2026, 1, 1),
      );

  ActivityModel makeActivity({bool isCharged = true}) => ActivityModel(
        activityId: 10,
        categoryId: 1,
        categoryName: 'Học thuật',
        organizerId: 1,
        activityName: 'ICPC Contest',
        description: 'Mô tả',
        isCharged: isCharged,
        startTime: DateTime(2026, 12, 20, 8),
        endTime: DateTime(2026, 12, 20, 17),
        registrationDeadline: DateTime(2026, 12, 18),
        maxParticipants: 100,
        status: 'Published',
        createdAt: DateTime(2026, 12, 1),
      );

  tearDown(() {
    AuthProvider.instance.setSessionForTest(null, null);
  });

  testWidgets('Student ActivityDetailPage hides admin controls, supports cancel & QR payment state', (
    WidgetTester tester,
  ) async {
    AuthProvider.instance.setSessionForTest(makeUser('Student'), 'tok');

    var registrationsData = <Map<String, dynamic>>[
      {
        'registrationId': 55,
        'studentId': 2,
        'studentCode': 'SV002',
        'studentName': 'Sinh Vien A',
        'activityId': 10,
        'activityName': 'ICPC Contest',
        'registeredAt': '2026-12-09T10:00:00Z',
        'status': 'Pending',
        'isPayed': false,
        'isCharged': true,
      }
    ];
    var deletedCalled = false;

    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path.endsWith('/registrations')) {
        return utf8Json(registrationsData, 200);
      }
      if (request.method == 'DELETE' && request.url.path.endsWith('/registrations/55')) {
        deletedCalled = true;
        registrationsData = [];
        return http.Response('', 204);
      }
      if (request.method == 'GET' && request.url.path.endsWith('/activities')) {
        return utf8Json([], 200);
      }
      return http.Response('Not Found', 404);
    });

    final apiClient = ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient);
    final provider = ActivityProvider(
      categoryRepo: ActivityCategoryRepository(apiClient: apiClient),
      activityRepo: ActivityRepository(apiClient: apiClient),
      registrationRepo: RegistrationRepository(apiClient: apiClient),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ActivityDetailPage(
          activity: makeActivity(isCharged: true),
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

    expect(deletedCalled, isTrue);
    expect(find.text('Register & Pay via QR'), findsOneWidget);

    provider.dispose();
  });

  testWidgets('Student ActivityDetailPage shows Đã thanh toán when isPayed is true', (
    WidgetTester tester,
  ) async {
    AuthProvider.instance.setSessionForTest(makeUser('Student'), 'tok');

    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path.endsWith('/registrations')) {
        return utf8Json([
          {
            'registrationId': 56,
            'studentId': 2,
            'studentCode': 'SV002',
            'studentName': 'Sinh Vien A',
            'activityId': 10,
            'activityName': 'ICPC Contest',
            'registeredAt': '2026-12-09T10:00:00Z',
            'status': 'Pending',
            'isPayed': true,
            'isCharged': true,
          }
        ], 200);
      }
      return http.Response('Not Found', 404);
    });

    final apiClient = ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient);
    final provider = ActivityProvider(
      categoryRepo: ActivityCategoryRepository(apiClient: apiClient),
      activityRepo: ActivityRepository(apiClient: apiClient),
      registrationRepo: RegistrationRepository(apiClient: apiClient),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ActivityDetailPage(
          activity: makeActivity(isCharged: true),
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
    AuthProvider.instance.setSessionForTest(makeUser('Admin'), 'tok');

    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path.endsWith('/registrations')) {
        return utf8Json([
          {
            'registrationId': 70,
            'studentId': 2,
            'studentCode': 'SV002',
            'studentName': 'Sinh Vien A',
            'activityId': 10,
            'activityName': 'ICPC Contest',
            'registeredAt': '2026-12-09T10:00:00Z',
            'status': 'Approved',
            'isPayed': true,
            'isCharged': true,
          }
        ], 200);
      }
      return http.Response('Not Found', 404);
    });

    final apiClient = ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient);
    final provider = ActivityProvider(
      categoryRepo: ActivityCategoryRepository(apiClient: apiClient),
      activityRepo: ActivityRepository(apiClient: apiClient),
      registrationRepo: RegistrationRepository(apiClient: apiClient),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ActivityDetailPage(
          activity: makeActivity(isCharged: true),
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
    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path.endsWith('/activitycategories')) {
        return utf8Json([
          {'categoryId': 3, 'categoryName': 'Thể thao', 'description': 'Hoạt động thể thao'},
        ], 200);
      }
      if (request.method == 'GET' && request.url.path.endsWith('/activities')) {
        return utf8Json([], 200);
      }
      return http.Response('Not Found', 404);
    });

    final apiClient = ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient);
    final provider = ActivityProvider(
      categoryRepo: ActivityCategoryRepository(apiClient: apiClient),
      activityRepo: ActivityRepository(apiClient: apiClient),
      registrationRepo: RegistrationRepository(apiClient: apiClient),
    );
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
    await tester.tap(find.text('Thể thao'));
    await tester.pumpAndSettle();

    expect(poppedCategoryId, 3);
    provider.dispose();
  });

  testWidgets('RegistrationListPage shows Đăng ký của tôi for Student and navigates to ActivityDetailPage', (
    WidgetTester tester,
  ) async {
    AuthProvider.instance.setSessionForTest(makeUser('Student'), 'tok');

    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path.endsWith('/registrations')) {
        return utf8Json([
          {
            'registrationId': 80,
            'studentId': 2,
            'studentCode': 'SV002',
            'studentName': 'Sinh Vien A',
            'activityId': 10,
            'activityName': 'ICPC Contest',
            'registeredAt': '2026-12-09T10:00:00Z',
            'status': 'Pending',
            'isPayed': false,
            'isCharged': true,
          }
        ], 200);
      }
      if (request.method == 'GET' && request.url.path.endsWith('/activities/10')) {
        return utf8Json({
          'activityId': 10,
          'categoryId': 1,
          'categoryName': 'Học thuật',
          'organizerId': 1,
          'activityName': 'ICPC Contest',
          'description': 'Mô tả ICPC',
          'isCharged': true,
          'startTime': '2026-12-20T08:00:00Z',
          'endTime': '2026-12-20T17:00:00Z',
          'registrationDeadline': '2026-12-18T00:00:00Z',
          'maxParticipants': 100,
          'currentParticipants': 1,
          'status': 'Published',
          'createdAt': '2026-12-01T00:00:00Z',
        }, 200);
      }
      return http.Response('Not Found', 404);
    });

    final apiClient = ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient);
    final provider = ActivityProvider(
      categoryRepo: ActivityCategoryRepository(apiClient: apiClient),
      activityRepo: ActivityRepository(apiClient: apiClient),
      registrationRepo: RegistrationRepository(apiClient: apiClient),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: RegistrationListPage(activityProvider: provider),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Registrations'), findsOneWidget);
    expect(find.text('ICPC Contest'), findsOneWidget);

    await tester.tap(find.text('ICPC Contest'));
    await tester.pumpAndSettle();

    expect(find.text('Mô tả ICPC'), findsOneWidget);
    provider.dispose();
  });
}
