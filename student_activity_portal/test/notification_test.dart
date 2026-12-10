import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_activity_portal/business/providers/auth_provider.dart';
import 'package:student_activity_portal/business/providers/notification_provider.dart';
import 'package:student_activity_portal/data/datasources/local/db_helper.dart';
import 'package:student_activity_portal/data/models/notification_item.dart';
import 'package:student_activity_portal/data/models/user.dart';
import 'package:student_activity_portal/data/repositories/notification_repository.dart';
import 'package:student_activity_portal/presentation/pages/notifications/notification_list_page.dart';

void main() {
  setUp(() async {
    await DbHelper.instance.initInMemoryForTest();
    AuthProvider.instance.setSessionForTest(
      UserModel(
        userId: 2,
        username: 'sv001',
        email: 'sv001@student.edu.vn',
        fullName: 'Trần Minh Anh',
        role: 'Student',
        isActive: true,
        createdAt: DateTime(2026, 12, 3),
      ),
      'local-2',
    );
  });

  tearDown(() async {
    AuthProvider.instance.setSessionForTest(null, null);
    await DbHelper.instance.closeForTest();
  });

  test('NotificationItemModel parses JSON correctly', () {
    final model = NotificationItemModel.fromJson({
      'notificationId': 1,
      'title': 'ICPC Programming Contest Open',
      'content': 'IT Faculty students register before December 10.',
      'createdAt': '2026-12-07T08:00:00Z',
      'isRead': false,
      'readAt': null,
      'recipientCount': 5,
      'readCount': 1,
    });

    expect(model.notificationId, 1);
    expect(model.title, 'ICPC Programming Contest Open');
    expect(model.isRead, false);
    expect(model.recipientCount, 5);
    expect(model.readCount, 1);
  });

  test('NotificationRepository CRUD works against SQLite', () async {
    final repo = NotificationRepository();

    final myItems = await repo.getMyNotifications();
    expect(myItems.length, 2);

    final allItems = await repo.getNotifications();
    expect(allItems.length, 2);

    final created = await repo.createNotification(
      title: 'AI Workshop',
      content: 'Saturday at Hall A.',
    );
    expect(created.title, 'AI Workshop');

    final readItem = await repo.markAsRead(created.notificationId);
    expect(readItem.isRead, true);

    await repo.deleteNotification(created.notificationId);
    final afterDelete = await repo.getNotifications();
    expect(afterDelete.length, 2);
  });

  test('NotificationProvider loads personal vs manager notifications by role', () async {
    final provider = NotificationProvider();

    await provider.loadNotifications(isManager: false);
    expect(provider.notifications.length, 2);
    expect(provider.unreadCount, 2);

    await provider.loadNotifications(isManager: true);
    expect(provider.notifications.length, 2);
    provider.dispose();
  });

  testWidgets('NotificationListPage hides create and delete actions for Student role', (
    WidgetTester tester,
  ) async {
    final provider = NotificationProvider();

    await tester.pumpWidget(
      MaterialApp(
        home: NotificationListPage(
          notificationProvider: provider,
          canManageOverride: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chào mừng đến với Cổng Hoạt Động Sinh Viên'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.tap(find.text('Chào mừng đến với Cổng Hoạt Động Sinh Viên'));
    await tester.pumpAndSettle();

    expect(find.text('Hệ thống đã sẵn sàng cho học kỳ mới.'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Close'), findsOneWidget);
    provider.dispose();
  });

  testWidgets('NotificationListPage shows create and delete actions for Admin role', (
    WidgetTester tester,
  ) async {
    final provider = NotificationProvider();

    await tester.pumpWidget(
      MaterialApp(
        home: NotificationListPage(
          notificationProvider: provider,
          canManageOverride: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FloatingActionButton), findsOneWidget);

    await tester.tap(find.text('Chào mừng đến với Cổng Hoạt Động Sinh Viên'));
    await tester.pumpAndSettle();

    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);
    provider.dispose();
  });
}
