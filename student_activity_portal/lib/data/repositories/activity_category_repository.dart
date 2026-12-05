import 'dart:convert';

import '../datasources/remote/api_client.dart';
import '../datasources/remote/api_config.dart';
import '../models/activity_category.dart';

class ActivityCategoryRepository {
  final ApiClient _apiClient;

  ActivityCategoryRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient(baseUrl: ApiConfig.baseUrl);

  Future<List<ActivityCategoryModel>> getCategories() async {
    final response = await _apiClient.get('/activitycategories');
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data
          .map((e) => ActivityCategoryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Không thể tải danh mục hoạt động (${response.statusCode})');
  }

  Future<ActivityCategoryModel> createCategory({
    required String categoryName,
    String? description,
  }) async {
    final response = await _apiClient.post(
      '/activitycategories',
      body: {'categoryName': categoryName, 'description': description},
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return ActivityCategoryModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    }
    throw Exception('Không thể tạo danh mục (${response.statusCode})');
  }

  Future<ActivityCategoryModel> updateCategory({
    required int categoryId,
    required String categoryName,
    String? description,
  }) async {
    final response = await _apiClient.put(
      '/activitycategories/$categoryId',
      body: {'categoryName': categoryName, 'description': description},
    );
    if (response.statusCode == 200) {
      return ActivityCategoryModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    }
    throw Exception('Không thể cập nhật danh mục (${response.statusCode})');
  }

  Future<void> deleteCategory(int categoryId) async {
    final response = await _apiClient.delete('/activitycategories/$categoryId');
    if (response.statusCode == 204 || response.statusCode == 200) return;
    final body = utf8.decode(response.bodyBytes);
    throw Exception('Không thể xóa danh mục: $body');
  }

  void dispose() => _apiClient.dispose();
}
