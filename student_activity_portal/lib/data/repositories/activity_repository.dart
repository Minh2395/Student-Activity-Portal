import 'dart:convert';

import 'package:http/http.dart' as http;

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

  Future<List<String>> uploadImages(
    List<({String name, String? path, List<int>? bytes})> files,
  ) async {
    final multipartFiles = <http.MultipartFile>[];
    for (final f in files) {
      if (f.bytes != null) {
        multipartFiles.add(
          http.MultipartFile.fromBytes('files', f.bytes!, filename: f.name),
        );
      } else if (f.path != null) {
        multipartFiles.add(
          await http.MultipartFile.fromPath('files', f.path!, filename: f.name),
        );
      }
    }
    if (multipartFiles.isEmpty) return const [];

    final response = await _apiClient.postMultipart(
      '/activities/upload-images',
      multipartFiles,
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data.map((e) => e.toString()).toList();
    }
    throw Exception('Không thể tải ảnh lên (${response.statusCode})');
  }

  Future<ActivityModel> createActivity({
    required int categoryId,
    required String activityName,
    String? description,
    List<String>? images,
    bool? isCharged,
    String? location,
    required DateTime startTime,
    required DateTime endTime,
    required DateTime registrationDeadline,
    required int maxParticipants,
    String status = 'Published',
  }) async {
    final normalizedImages = (images ?? const <String>[])
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final response = await _apiClient.post(
      '/activities',
      body: {
        'categoryId': categoryId,
        'activityName': activityName,
        'description': description,
        'image': normalizedImages.isNotEmpty ? normalizedImages.first : null,
        'images': normalizedImages,
        'isCharged': isCharged,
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
    List<String>? images,
    bool? isCharged,
    String? location,
    required DateTime startTime,
    required DateTime endTime,
    required DateTime registrationDeadline,
    required int maxParticipants,
    String status = 'Published',
  }) async {
    final normalizedImages = images
        ?.map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final response = await _apiClient.put(
      '/activities/$activityId',
      body: {
        'categoryId': categoryId,
        'activityName': activityName,
        'description': description,
        if (normalizedImages != null) ...{
          'image': normalizedImages.isNotEmpty ? normalizedImages.first : null,
          'images': normalizedImages,
        },
        'isCharged': isCharged,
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

  Future<void> deleteUploadedImage(String path) async {
    final encoded = Uri.encodeQueryComponent(path);
    final response = await _apiClient.delete('/activities/images?path=$encoded');
    if (response.statusCode == 204 || response.statusCode == 200) return;
    throw Exception('Không thể xóa ảnh (${response.statusCode})');
  }

  Future<void> deleteActivity(int activityId) async {
    final response = await _apiClient.delete('/activities/$activityId');
    if (response.statusCode == 204 || response.statusCode == 200) return;
    throw Exception('Không thể xóa hoạt động (${response.statusCode})');
  }

  void dispose() => _apiClient.dispose();
}
