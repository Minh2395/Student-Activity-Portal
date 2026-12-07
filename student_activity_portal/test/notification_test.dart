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
  test('NotificationItemModel parses JSON correctly', () {
    final model = NotificationItemModel.fromJson({
      'notificationId': 1,
      'title': 'Mở đăng ký Cuộc thi ICPC',
      'content': 'Sinh viên Khoa CNTT đăng ký trước ngày 10/12.',
      'createdAt': '2026-12-07T08:00:00Z',
      'isRead': false,
      'readAt': null,
      'recipientCount': 5,
      'readCount': 1,
    });

    expect(model.notificationId, 1);
    expect(model.title, 'Mở đăng ký Cuộc thi ICPC');
    expect(model.isRead, false);
    expect(model.recipientCount, 5);
    expect(model.readCount, 1);
  });

  test('NotificationRepository CRUD calls expected endpoints', () async {
    final items = [
      {
        'notificationId': 1,
        'title': 'Thông báo Đoàn',
        'content': 'Tham gia ngày hội việc làm CNTT.',
        'createdAt': '2026-12-07T08:00:00Z',
        'isRead': false,
        'readAt': null,
        'recipientCount': 2,
        'readCount': 0,
      },
    ];

    http.Response utf8Json(Object data, int statusCode) {
      return http.Response.bytes(
        utf8.encode(jsonEncode(data)),
        statusCode,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }

    final mockClient = MockClient((request) async {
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

    final fetched = await repo.getNotifications();
    expect(fetched.length, 1);
    expect(fetched.first.title, 'Thông báo Đoàn');

    final created = await repo.createNotification(
      title: 'Hội thảo AI',
      content: 'Thứ 7 tại Hội trường A.',
    );
    expect(created.notificationId, 2);

    final readItem = await repo.markAsRead(1);
    expect(readItem.isRead, true);

    await repo.deleteNotification(1);
    repo.dispose();
  });

  test('NotificationProvider manages state and unreadCount', () async {
    final mockClient = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode([
              {
                'notificationId': 1,
                'title': 'Thông báo 1',
                'content': 'Nội dung 1',
                'createdAt': '2026-12-07T08:00:00Z',
                'isRead': false,
                'readAt': null,
                'recipientCount': 1,
                'readCount': 0,
              },
            ]),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.method == 'PUT') {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'notificationId': 1,
              'title': 'Thông báo 1',
              'content': 'Nội dung 1',
              'createdAt': '2026-12-07T08:00:00Z',
              'isRead': true,
              'readAt': '2026-12-07T08:10:00Z',
              'recipientCount': 1,
              'readCount': 1,
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('', 204);
    });

    final provider = NotificationProvider(
      repository: NotificationRepository(
        apiClient: ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient),
      ),
    );

    await provider.loadNotifications();
    expect(provider.notifications.length, 1);
    expect(provider.unreadCount, 1);

    await provider.markAsRead(1);
    expect(provider.unreadCount, 0);
    expect(provider.notifications.first.isRead, true);

    final deleted = await provider.deleteNotification(1);
    expect(deleted, true);
    expect(provider.notifications, isEmpty);
    provider.dispose();
  });

  testWidgets('NotificationListPage renders notifications and detail dialog', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode([
              {
                'notificationId': 1,
                'title': 'Lịch thi Olympic Tin học',
                'content': 'Tập trung lúc 7h30 tại phòng C201.',
                'createdAt': '2026-12-07T08:00:00Z',
                'isRead': false,
                'readAt': null,
                'recipientCount': 1,
                'readCount': 0,
              },
            ]),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'notificationId': 1,
            'title': 'Lịch thi Olympic Tin học',
            'content': 'Tập trung lúc 7h30 tại phòng C201.',
            'createdAt': '2026-12-07T08:00:00Z',
            'isRead': true,
            'readAt': '2026-12-07T08:10:00Z',
            'recipientCount': 1,
            'readCount': 1,
          }),
        ),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final provider = NotificationProvider(
      repository: NotificationRepository(
        apiClient: ApiClient(baseUrl: 'http://localhost:5157/api', client: mockClient),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: NotificationListPage(notificationProvider: provider)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lịch thi Olympic Tin học'), findsOneWidget);

    await tester.tap(find.text('Lịch thi Olympic Tin học'));
    await tester.pumpAndSettle();

    expect(find.text('Tập trung lúc 7h30 tại phòng C201.'), findsOneWidget);
  });
}
