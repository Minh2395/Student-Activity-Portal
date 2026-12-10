import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_activity_portal/business/providers/activity_provider.dart';
import 'package:student_activity_portal/data/datasources/remote/api_client.dart';
import 'package:student_activity_portal/data/models/activity.dart';
import 'package:student_activity_portal/data/repositories/activity_category_repository.dart';
import 'package:student_activity_portal/data/repositories/activity_repository.dart';
import 'package:student_activity_portal/data/repositories/registration_repository.dart';
import 'package:student_activity_portal/presentation/pages/activities/activity_detail_page.dart';
import 'package:student_activity_portal/presentation/pages/activities/add_activity_page.dart';

http.Response _utf8Json(Object data, int statusCode) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(data)),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  test('ActivityModel handles old JSON without image/isCharged and new JSON with them', () {
    final legacy = ActivityModel.fromJson({
      'activityId': 3,
      'categoryId': 1,
      'organizerId': 1,
      'activityName': 'Workshop Flutter & .NET 9',
      'description': 'Thực hành xây dựng ứng dụng đa nền tảng',
      'startTime': '2026-12-10T08:00:00',
      'endTime': '2026-12-10T11:00:00',
      'registrationDeadline': '2026-12-08T23:59:00',
      'maxParticipants': 50,
      'status': 'Published',
      'createdAt': '2026-12-01T10:00:00',
    });

    expect(legacy.image, isNull);
    expect(legacy.images, isEmpty);
    expect(legacy.isCharged, isNull);
    expect(legacy.description, 'Thực hành xây dựng ứng dụng đa nền tảng');

    final modern = ActivityModel.fromJson({
      'activityId': 10,
      'categoryId': 1,
      'organizerId': 1,
      'activityName': 'Cuộc thi Hackathon',
      'description': 'Mô tả chi tiết',
      'image': 'assets/images/hack1.png',
      'images': ['assets/images/hack1.png', 'assets/images/hack2.png'],
      'isCharged': true,
      'startTime': '2026-12-15T08:00:00',
      'endTime': '2026-12-15T17:00:00',
      'registrationDeadline': '2026-12-14T23:59:00',
      'maxParticipants': 100,
      'status': 'Published',
      'createdAt': '2026-12-08T10:00:00',
    });

    expect(modern.image, 'assets/images/hack1.png');
    expect(modern.images, ['assets/images/hack1.png', 'assets/images/hack2.png']);
    expect(modern.isCharged, true);
  });

  test('ActivityRepository sends description, multiple images, and isCharged on create/update', () async {
    Map<String, dynamic>? lastPostBody;
    Map<String, dynamic>? lastPutBody;

    final mockClient = MockClient((request) async {
      if (request.method == 'POST' && request.url.path.endsWith('/activities')) {
        lastPostBody = jsonDecode(request.body) as Map<String, dynamic>;
        return _utf8Json({
          'activityId': 99,
          'categoryId': lastPostBody!['categoryId'],
          'organizerId': 1,
          'activityName': lastPostBody!['activityName'],
          'description': lastPostBody!['description'],
          'image': lastPostBody!['image'],
          'images': lastPostBody!['images'],
          'isCharged': lastPostBody!['isCharged'],
          'startTime': lastPostBody!['startTime'],
          'endTime': lastPostBody!['endTime'],
          'registrationDeadline': lastPostBody!['registrationDeadline'],
          'maxParticipants': lastPostBody!['maxParticipants'],
          'status': 'Published',
          'createdAt': '2026-12-08T10:00:00',
        }, 201);
      }

      if (request.method == 'PUT' && request.url.path.endsWith('/activities/3')) {
        lastPutBody = jsonDecode(request.body) as Map<String, dynamic>;
        return _utf8Json({
          'activityId': 3,
          'categoryId': lastPutBody!['categoryId'],
          'organizerId': 1,
          'activityName': lastPutBody!['activityName'],
          'description': lastPutBody!['description'],
          'image': lastPutBody!['image'],
          'images': lastPutBody!['images'],
          'isCharged': lastPutBody!['isCharged'],
          'startTime': lastPutBody!['startTime'],
          'endTime': lastPutBody!['endTime'],
          'registrationDeadline': lastPutBody!['registrationDeadline'],
          'maxParticipants': lastPutBody!['maxParticipants'],
          'status': lastPutBody!['status'],
          'createdAt': '2026-12-01T10:00:00',
        }, 200);
      }

      return http.Response('Not Found', 404);
    });

    final repo = ActivityRepository(
      apiClient: ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient),
    );

    final created = await repo.createActivity(
      categoryId: 1,
      activityName: 'Workshop AI',
      description: 'Mô tả AI',
      images: ['assets/images/ai1.png', 'assets/images/ai2.png'],
      isCharged: true,
      startTime: DateTime(2026, 12, 20, 8),
      endTime: DateTime(2026, 12, 20, 11),
      registrationDeadline: DateTime(2026, 12, 19, 23),
      maxParticipants: 60,
    );

    expect(lastPostBody!['description'], 'Mô tả AI');
    expect(lastPostBody!['image'], 'assets/images/ai1.png');
    expect(lastPostBody!['images'], ['assets/images/ai1.png', 'assets/images/ai2.png']);
    expect(lastPostBody!['isCharged'], true);
    expect(created.images.length, 2);

    // Update legacy record #3: switch to free and clear images
    final updated = await repo.updateActivity(
      activityId: 3,
      categoryId: 1,
      activityName: 'Workshop Flutter & .NET 9',
      description: 'Mô tả mới cho data cũ',
      images: const [],
      isCharged: false,
      startTime: DateTime(2026, 12, 10, 8),
      endTime: DateTime(2026, 12, 10, 11),
      registrationDeadline: DateTime(2026, 12, 8, 23),
      maxParticipants: 50,
    );

    expect(lastPutBody!['image'], isNull);
    expect(lastPutBody!['images'], isEmpty);
    expect(lastPutBody!['isCharged'], false);
    expect(updated.isCharged, false);
    expect(updated.images, isEmpty);
    repo.dispose();
  });

  test('ActivityRepository uploadImages sends multipart POST and parses paths', () async {
    final mockClient = MockClient((request) async {
      if (request.method == 'POST' &&
          request.url.path.endsWith('/activities/upload-images')) {
        return _utf8Json(
          ['assets/images/anh1.png', 'assets/images/anh2.png'],
          200,
        );
      }
      return http.Response('Not Found', 404);
    });

    final repo = ActivityRepository(
      apiClient: ApiClient(
        baseUrl: 'http://localhost:5157/api',
        client: mockClient,
      ),
    );

    final paths = await repo.uploadImages([
      (name: 'anh1.png', path: null, bytes: [1, 2, 3]),
      (name: 'anh2.png', path: null, bytes: [4, 5, 6]),
    ]);

    expect(paths, ['assets/images/anh1.png', 'assets/images/anh2.png']);
    repo.dispose();
  });

  testWidgets('AddActivityPage supports adding, editing, deleting multiple images, description, and fee toggle', (
    WidgetTester tester,
  ) async {
    Map<String, dynamic>? submittedPutBody;

    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path.endsWith('/activitycategories')) {
        return _utf8Json([
          {'categoryId': 1, 'categoryName': 'Học thuật'},
        ], 200);
      }
      if (request.method == 'GET' && request.url.path.endsWith('/activities')) {
        return _utf8Json([], 200);
      }
      if (request.method == 'PUT' && request.url.path.endsWith('/activities/3')) {
        submittedPutBody = jsonDecode(request.body) as Map<String, dynamic>;
        return _utf8Json({
          'activityId': 3,
          'categoryId': 1,
          'organizerId': 1,
          'activityName': submittedPutBody!['activityName'],
          'description': submittedPutBody!['description'],
          'image': submittedPutBody!['image'],
          'images': submittedPutBody!['images'],
          'isCharged': submittedPutBody!['isCharged'],
          'startTime': submittedPutBody!['startTime'],
          'endTime': submittedPutBody!['endTime'],
          'registrationDeadline': submittedPutBody!['registrationDeadline'],
          'maxParticipants': submittedPutBody!['maxParticipants'],
          'status': 'Published',
          'createdAt': '2026-12-01T10:00:00',
        }, 200);
      }
      return http.Response('[]', 200);
    });

    final apiClient = ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient);
    final provider = ActivityProvider(
      categoryRepo: ActivityCategoryRepository(apiClient: apiClient),
      activityRepo: ActivityRepository(apiClient: apiClient),
      registrationRepo: RegistrationRepository(apiClient: apiClient),
    );
    await provider.loadInitial();

    // Edit an existing legacy activity (null image/isCharged)
    final legacyActivity = ActivityModel(
      activityId: 3,
      categoryId: 1,
      organizerId: 1,
      activityName: 'Workshop cũ',
      description: 'Mô tả cũ',
      startTime: DateTime(2026, 12, 10, 8),
      endTime: DateTime(2026, 12, 10, 11),
      registrationDeadline: DateTime(2026, 12, 8, 23),
      maxParticipants: 50,
      status: 'Published',
      createdAt: DateTime(2026, 12, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AddActivityPage(
          activityProvider: provider,
          activity: legacyActivity,
          onPickImages: () async => [
            'assets/images/anh1.png',
            'assets/images/anh2.png',
          ],
        ),
      ),
    );

    // 1. Update description (single box)
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mô tả cũ'),
      'Mô tả đã cập nhật',
    );

    // 2. Select Tính phí
    final feeChip = find.text('Paid');
    await tester.ensureVisible(feeChip);
    await tester.tap(feeChip);
    await tester.pump();

    // 3. Pick & upload 2 images via Thêm ảnh button
    final addImgBtn = find.text('Add Image');
    await tester.ensureVisible(addImgBtn);
    await tester.tap(addImgBtn);
    await tester.pumpAndSettle();

    expect(find.text('anh1.png'), findsOneWidget);
    expect(find.text('anh2.png'), findsOneWidget);

    // 4. Delete second image
    final deleteBtn = find.byTooltip('Delete Image').last;
    await tester.ensureVisible(deleteBtn);
    await tester.tap(deleteBtn);
    await tester.pump();
    expect(find.text('anh2.png'), findsNothing);

    // 5. Submit
    final saveBtn = find.text('Save Changes');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(submittedPutBody, isNotNull);
    expect(submittedPutBody!['description'], 'Mô tả đã cập nhật');
    expect(submittedPutBody!['isCharged'], true);
    expect(submittedPutBody!['images'], ['assets/images/anh1.png']);

    provider.dispose();
  });

  testWidgets('ActivityDetailPage displays images and fee status', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async => http.Response('[]', 200));
    final apiClient = ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient);
    final provider = ActivityProvider(
      categoryRepo: ActivityCategoryRepository(apiClient: apiClient),
      activityRepo: ActivityRepository(apiClient: apiClient),
      registrationRepo: RegistrationRepository(apiClient: apiClient),
    );

    final activity = ActivityModel(
      activityId: 10,
      categoryId: 1,
      categoryName: 'Học thuật',
      organizerId: 1,
      activityName: 'Hội thảo Flutter',
      description: 'Mô tả chi tiết hội thảo',
      image: 'assets/images/banner1.png',
      images: const ['assets/images/banner1.png', 'assets/images/banner2.png'],
      isCharged: false,
      startTime: DateTime(2026, 12, 10, 8),
      endTime: DateTime(2026, 12, 10, 11),
      registrationDeadline: DateTime(2026, 12, 8),
      maxParticipants: 50,
      status: 'Published',
      createdAt: DateTime(2026, 12, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ActivityDetailPage(activity: activity, activityProvider: provider),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mô tả chi tiết hội thảo'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Next Image'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous Image'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);

    provider.dispose();
  });
}
