import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_activity_portal/business/providers/activity_provider.dart';
import 'package:student_activity_portal/data/datasources/local/db_helper.dart';
import 'package:student_activity_portal/data/models/activity.dart';
import 'package:student_activity_portal/data/repositories/activity_repository.dart';
import 'package:student_activity_portal/presentation/pages/activities/activity_detail_page.dart';
import 'package:student_activity_portal/presentation/pages/activities/add_activity_page.dart';

void main() {
  setUp(() async {
    await DbHelper.instance.initInMemoryForTest();
  });

  tearDown(() async {
    await DbHelper.instance.closeForTest();
  });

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

  test('ActivityRepository saves description, multiple images, and isCharged in SQLite', () async {
    final repo = ActivityRepository();

    final created = await repo.createActivity(
      categoryId: 1,
      activityName: 'ICPC 2026',
      description: 'Thi thuật toán',
      images: ['assets/images/icpc1.png', 'assets/images/icpc2.png'],
      isCharged: true,
      location: 'Phòng C201',
      startTime: DateTime(2026, 12, 20, 8),
      endTime: DateTime(2026, 12, 20, 12),
      registrationDeadline: DateTime(2026, 12, 18),
      maxParticipants: 60,
    );

    expect(created.description, 'Thi thuật toán');
    expect(created.isCharged, true);
    expect(created.images, ['assets/images/icpc1.png', 'assets/images/icpc2.png']);

    final updated = await repo.updateActivity(
      activityId: created.activityId,
      categoryId: 1,
      activityName: 'ICPC 2026 Updated',
      description: 'Mô tả mới',
      images: ['assets/images/icpc2.png'],
      isCharged: false,
      location: 'Phòng C202',
      startTime: DateTime(2026, 12, 20, 8),
      endTime: DateTime(2026, 12, 20, 12),
      registrationDeadline: DateTime(2026, 12, 18),
      maxParticipants: 80,
    );

    expect(updated.activityName, 'ICPC 2026 Updated');
    expect(updated.isCharged, false);
    expect(updated.images, ['assets/images/icpc2.png']);
  });

  test('ActivityRepository preserves uploaded image filename', () async {
    final repo = ActivityRepository();
    final fileName = 'activity-image-${DateTime.now().microsecondsSinceEpoch}.png';
    final uploadedPaths = await repo.uploadImages([
      (name: fileName, path: null, bytes: [1, 2, 3]),
    ]);

    expect(uploadedPaths.single, contains('activity_images'));
    expect(uploadedPaths.single.split(RegExp(r'[/\\]')).last, fileName);
    await repo.deleteUploadedImage(uploadedPaths.single);
  });

  testWidgets('AddActivityPage supports adding, editing, deleting multiple images, description, and fee toggle', (
    WidgetTester tester,
  ) async {
    final provider = ActivityProvider();
    await provider.loadInitial();

    final legacyActivity = provider.activities.firstWhere((a) => a.activityId == 3);

    await tester.pumpWidget(
      MaterialApp(
        home: AddActivityPage(
          activityProvider: provider,
          activity: legacyActivity,
          onPickImages: () async => [
            r'C:\uploads\anh1.png',
            r'C:\uploads\anh2.png',
          ],
        ),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Thực hành xây dựng ứng dụng đa nền tảng'),
      'Mô tả đã cập nhật',
    );

    final feeChip = find.text('Paid');
    await tester.ensureVisible(feeChip);
    await tester.tap(feeChip);
    await tester.pump();

    final addImgBtn = find.text('Add Image');
    await tester.ensureVisible(addImgBtn);
    await tester.tap(addImgBtn);
    await tester.pumpAndSettle();

    expect(find.text('anh1.png'), findsOneWidget);
    expect(find.text('anh2.png'), findsOneWidget);

    final deleteBtn = find.byTooltip('Delete Image').last;
    await tester.ensureVisible(deleteBtn);
    await tester.tap(deleteBtn);
    await tester.pump();
    expect(find.text('anh2.png'), findsNothing);

    final saveBtn = find.text('Save Changes');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    final updated = await ActivityRepository().getActivityById(3);
    expect(updated.description, 'Mô tả đã cập nhật');
    expect(updated.isCharged, true);
    expect(updated.images, [r'C:\uploads\anh1.png']);

    provider.dispose();
  });

  testWidgets('ActivityDetailPage displays images and fee status', (
    WidgetTester tester,
  ) async {
    final provider = ActivityProvider();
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
