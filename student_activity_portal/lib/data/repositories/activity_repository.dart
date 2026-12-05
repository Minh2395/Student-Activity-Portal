import 'dart:convert';

import '../datasources/remote/api_client.dart';
import '../datasources/remote/api_config.dart';
import '../models/activity.dart';

class ActivityRepository {
  final ApiClient _apiClient;

  ActivityRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient(baseUrl: ApiConfig.baseUrl);

  Future<List<ActivityModel>> getActivities({int? categoryId}) async {
    final response = await _apiClient.get(
      '/activities',
      queryParameters: categoryId != null ? {'categoryId': '$categoryId'} : null,
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data
          .map((e) => ActivityModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Không thể tải danh sách hoạt động (${response.statusCode})');
  }

  Future<ActivityModel> getActivityById(int id) async {
    final response = await _apiClient.get('/activities/$id');
    if (response.statusCode == 200) {
      return ActivityModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    }
    throw Exception('Không thể tải chi tiết hoạt động (${response.statusCode})');
  }

  Future<ActivityModel> createActivity({
    required int categoryId,
    required String activityName,
    String? description,
    String? location,
    required DateTime startTime,
    required DateTime endTime,
    required DateTime registrationDeadline,
    required int maxParticipants,
    String status = 'Published',
  }) async {
    final response = await _apiClient.post(
      '/activities',
      body: {
        'categoryId': categoryId,
        'activityName': activityName,
        'description': description,
        'location': location,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'registrationDeadline': registrationDeadline.toIso8601String(),
        'maxParticipants': maxParticipants,
        'status': status,
      },
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return ActivityModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    }
    throw Exception('Không thể tạo hoạt động (${response.statusCode})');
  }

  Future<ActivityModel> updateActivity({
    required int activityId,
    required int categoryId,
    required String activityName,
    String? description,
    String? location,
    required DateTime startTime,
    required DateTime endTime,
    required DateTime registrationDeadline,
    required int maxParticipants,
    String status = 'Published',
  }) async {
    final response = await _apiClient.put(
      '/activities/$activityId',
      body: {
        'categoryId': categoryId,
        'activityName': activityName,
        'description': description,
        'location': location,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'registrationDeadline': registrationDeadline.toIso8601String(),
        'maxParticipants': maxParticipants,
        'status': status,
      },
    );
    if (response.statusCode == 200) {
      return ActivityModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    }
    throw Exception('Không thể cập nhật hoạt động (${response.statusCode})');
  }

  Future<void> deleteActivity(int activityId) async {
    final response = await _apiClient.delete('/activities/$activityId');
    if (response.statusCode == 204 || response.statusCode == 200) return;
    throw Exception('Không thể xóa hoạt động (${response.statusCode})');
  }

  void dispose() => _apiClient.dispose();
}
