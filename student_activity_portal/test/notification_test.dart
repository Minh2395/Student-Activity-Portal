import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_activity_portal/business/providers/notification_provider.dart';
import 'package:student_activity_portal/data/datasources/remote/api_client.dart';
import 'package:student_activity_portal/data/models/notification_item.dart';
import 'package:student_activity_portal/data/repositories/notification_repository.dart';
import 'package:student_activity_portal/presentation/pages/notifications/notification_list_page.dart';

void main() {
  http.Response utf8Json(Object data, int statusCode) {
    return http.Response.bytes(
      utf8.encode(jsonEncode(data)),
      statusCode,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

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

  test('NotificationRepository calls role-appropriate endpoints', () async {
    final items = [
      {
        'notificationId': 1,
        'title': 'Youth Union Notice',
        'content': 'Join the IT Career Day.',
        'createdAt': '2026-12-07T08:00:00Z',
        'isRead': false,
        'readAt': null,
        'recipientCount': 2,
        'readCount': 0,
      },
    ];

    final requestedPaths = <String>[];
    final mockClient = MockClient((request) async {
      requestedPaths.add('${request.method} ${request.url.path}');
      if (request.method == 'GET' && request.url.path.endsWith('/notifications/my')) {
        return utf8Json(items, 200);
      }
      if (request.method == 'GET' && request.url.path.endsWith('/notifications')) {
        return utf8Json(items, 200);
      }
      if (request.method == 'POST' && request.url.path.endsWith('/notifications')) {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return utf8Json({
          'notificationId': 2,
          'title': body['title'],
          'content': body['content'],
          'createdAt': '2026-12-07T09:00:00Z',
          'isRead': false,
          'readAt': null,
          'recipientCount': 2,
          'readCount': 0,
        }, 201);
      }
      if (request.method == 'PUT' && request.url.path.endsWith('/notifications/1/read')) {
        return utf8Json({
          ...items[0],
          'isRead': true,
          'readAt': '2026-12-07T09:05:00Z',
          'readCount': 1,
        }, 200);
      }
      if (request.method == 'DELETE' && request.url.path.endsWith('/notifications/1')) {
        return http.Response('', 204);
      }
      return http.Response('Not Found', 404);
    });

    final repo = NotificationRepository(
      apiClient: ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient),
    );

    final myItems = await repo.getMyNotifications();
    expect(myItems.length, 1);

    final allItems = await repo.getNotifications();
    expect(allItems.length, 1);

    final created = await repo.createNotification(
      title: 'AI Workshop',
      content: 'Saturday at Hall A.',
    );
    expect(created.notificationId, 2);

    final readItem = await repo.markAsRead(1);
    expect(readItem.isRead, true);

    await repo.deleteNotification(1);
    expect(requestedPaths, contains('GET /api/notifications/my'));
    expect(requestedPaths, contains('GET /api/notifications'));
    repo.dispose();
  });

  test('NotificationProvider loads personal vs manager notifications by role', () async {
    final requestedPaths = <String>[];
    final mockClient = MockClient((request) async {
      requestedPaths.add(request.url.path);
      return utf8Json([
        {
          'notificationId': 1,
          'title': 'Notice 1',
          'content': 'Content 1',
          'createdAt': '2026-12-07T08:00:00Z',
          'isRead': false,
          'readAt': null,
          'recipientCount': 1,
          'readCount': 0,
        },
      ], 200);
    });

    final provider = NotificationProvider(
      repository: NotificationRepository(
        apiClient: ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient),
      ),
    );

    await provider.loadNotifications(isManager: false);
    expect(requestedPaths.last, '/api/notifications/my');
    expect(provider.unreadCount, 1);

    await provider.loadNotifications(isManager: true);
    expect(requestedPaths.last, '/api/notifications');
    provider.dispose();
  });

  testWidgets('NotificationListPage hides create and delete actions for Student role', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async {
      if (request.method == 'GET') {
        return utf8Json([
          {
            'notificationId': 1,
            'title': 'Olympiad Schedule',
            'content': 'Gather at 07:30 in Room C201.',
            'createdAt': '2026-12-07T08:00:00Z',
            'isRead': false,
            'readAt': null,
            'recipientCount': 1,
            'readCount': 0,
          },
        ], 200);
      }
      return utf8Json({
        'notificationId': 1,
        'title': 'Olympiad Schedule',
        'content': 'Gather at 07:30 in Room C201.',
        'createdAt': '2026-12-07T08:00:00Z',
        'isRead': true,
        'readAt': '2026-12-07T08:10:00Z',
        'recipientCount': 1,
        'readCount': 1,
      }, 200);
    });

    final provider = NotificationProvider(
      repository: NotificationRepository(
        apiClient: ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: NotificationListPage(
          notificationProvider: provider,
          canManageOverride: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Olympiad Schedule'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.tap(find.text('Olympiad Schedule'));
    await tester.pumpAndSettle();

    expect(find.text('Gather at 07:30 in Room C201.'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets('NotificationListPage shows create and delete actions for Admin role', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async {
      if (request.method == 'GET') {
        return utf8Json([
          {
            'notificationId': 1,
            'title': 'Admin Notice',
            'content': 'Admin detail body.',
            'createdAt': '2026-12-07T08:00:00Z',
            'isRead': false,
            'readAt': null,
            'recipientCount': 4,
            'readCount': 2,
          },
        ], 200);
      }
      return utf8Json({
        'notificationId': 1,
        'title': 'Admin Notice',
        'content': 'Admin detail body.',
        'createdAt': '2026-12-07T08:00:00Z',
        'isRead': true,
        'readAt': '2026-12-07T08:10:00Z',
        'recipientCount': 4,
        'readCount': 3,
      }, 200);
    });

    final provider = NotificationProvider(
      repository: NotificationRepository(
        apiClient: ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient),
      ),
    );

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

    await tester.tap(find.text('Admin Notice'));
    await tester.pumpAndSettle();

    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);
  });
}
