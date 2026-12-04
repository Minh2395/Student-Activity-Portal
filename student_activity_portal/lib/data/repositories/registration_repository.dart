import 'dart:convert';

import '../datasources/remote/api_client.dart';
import '../datasources/remote/api_config.dart';
import '../models/registration.dart';

class RegistrationRepository {
  final ApiClient _apiClient;

  RegistrationRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient(baseUrl: ApiConfig.baseUrl);

  Future<List<RegistrationModel>> getRegistrations({
    int? studentId,
    int? activityId,
  }) async {
    final params = <String, String>{};
    if (studentId != null) params['studentId'] = '$studentId';
    if (activityId != null) params['activityId'] = '$activityId';

    final response = await _apiClient.get(
      '/registrations',
      queryParameters: params.isEmpty ? null : params,
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
      return data
          .map((e) => RegistrationModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Không thể tải danh sách đăng ký (${response.statusCode})');
  }

  Future<RegistrationModel> register({
    required int studentId,
    required int activityId,
  }) async {
    final response = await _apiClient.post(
      '/registrations',
      body: {'studentId': studentId, 'activityId': activityId},
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return RegistrationModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception(body['message'] ?? 'Đăng ký thất bại');
  }

  Future<RegistrationModel> updateStatus({
    required int registrationId,
    required String status,
  }) async {
    final response = await _apiClient.put(
      '/registrations/$registrationId/status',
      body: {'status': status},
    );
    if (response.statusCode == 200) {
      return RegistrationModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    }
    throw Exception('Không thể cập nhật trạng thái (${response.statusCode})');
  }

  Future<void> deleteRegistration(int registrationId) async {
    final response = await _apiClient.delete('/registrations/$registrationId');
    if (response.statusCode == 204 || response.statusCode == 200) return;
    throw Exception('Không thể xóa đăng ký (${response.statusCode})');
  }

  void dispose() => _apiClient.dispose();
}
