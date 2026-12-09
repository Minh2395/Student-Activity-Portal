import 'dart:convert';

import '../datasources/remote/api_client.dart';
import '../datasources/remote/api_config.dart';
import '../models/notification_item.dart';

class NotificationRepository {
  final ApiClient _apiClient;

  NotificationRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient(baseUrl: ApiConfig.baseUrl);

  Future<List<NotificationItemModel>> getMyNotifications() async {
    final response = await _apiClient.get('/notifications/my');
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data
          .map((e) => NotificationItemModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Failed to load notifications (${response.statusCode})');
  }

  Future<List<NotificationItemModel>> getNotifications({int? userId}) async {
    final response = await _apiClient.get(
      '/notifications',
      queryParameters: userId != null ? {'userId': '$userId'} : null,
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data
          .map((e) => NotificationItemModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Failed to load notifications (${response.statusCode})');
  }

  Future<NotificationItemModel> createNotification({
    required String title,
    required String content,
    List<int>? userIds,
  }) async {
    final response = await _apiClient.post(
      '/notifications',
      body: {
        'title': title,
        'content': content,
        if (userIds != null && userIds.isNotEmpty) 'userIds': userIds,
      },
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return NotificationItemModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    }
    throw Exception('Failed to create notification (${response.statusCode})');
  }

  Future<NotificationItemModel> markAsRead(int notificationId) async {
    final response = await _apiClient.put('/notifications/$notificationId/read');
    if (response.statusCode == 200) {
      return NotificationItemModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    }
    throw Exception(
      'Failed to mark notification as read (${response.statusCode})',
    );
  }

  Future<void> deleteNotification(int notificationId) async {
    final response = await _apiClient.delete('/notifications/$notificationId');
    if (response.statusCode == 204 || response.statusCode == 200) return;
    throw Exception('Failed to delete notification (${response.statusCode})');
  }

  void dispose() => _apiClient.dispose();
}
