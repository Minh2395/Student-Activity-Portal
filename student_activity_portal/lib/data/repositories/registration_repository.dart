import 'dart:convert';

import '../datasources/remote/api_client.dart';
import '../datasources/remote/api_config.dart';
import '../models/payment_receipt.dart';
import '../models/registration.dart';

class RegistrationRepository {
  final ApiClient _apiClient;

  RegistrationRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient(baseUrl: ApiConfig.baseUrl);

  String _extractErrorMessage(String rawBody, int statusCode) {
    final trimmed = rawBody.trim();
    if (trimmed.isEmpty) {
      if (statusCode == 401) {
        return 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại (401).';
      }
      if (statusCode == 403) {
        return 'Bạn không có quyền thực hiện thao tác này (403).';
      }
      return 'Đăng ký thất bại (mã lỗi $statusCode).';
    }

    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map && decoded['message'] != null) {
        return decoded['message'].toString();
      }
      if (decoded is Map && decoded['title'] != null) {
        return decoded['title'].toString();
      }
    } catch (_) {
      // Body không phải JSON hợp lệ
    }

    return trimmed;
  }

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
      final raw = utf8.decode(response.bodyBytes).trim();
      if (raw.isEmpty) return [];
      final List<dynamic> data = jsonDecode(raw);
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
    final raw = utf8.decode(response.bodyBytes);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return RegistrationModel.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    }
    throw Exception(_extractErrorMessage(raw, response.statusCode));
  }

  Future<RegistrationModel> registerForCurrentUser({
    required int activityId,
    int? userId,
  }) async {
    final body = <String, dynamic>{'activityId': activityId};
    if (userId != null) {
      body['userId'] = userId;
    }

    final response = await _apiClient.post(
      '/registrations/me',
      body: body,
    );
    final raw = utf8.decode(response.bodyBytes);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return RegistrationModel.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    }
    throw Exception(_extractErrorMessage(raw, response.statusCode));
  }

  Future<RegistrationModel> updateStatus({
    required int registrationId,
    required String status,
  }) async {
    final response = await _apiClient.put(
      '/registrations/$registrationId/status',
      body: {'status': status},
    );
    final raw = utf8.decode(response.bodyBytes);
    if (response.statusCode == 200) {
      return RegistrationModel.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    }
    throw Exception(_extractErrorMessage(raw, response.statusCode));
  }

  Future<PaymentReceiptModel> simulatePayment(int registrationId) async {
    final response = await _apiClient.post(
      '/registrations/$registrationId/pay',
    );
    final raw = utf8.decode(response.bodyBytes);
    if (response.statusCode == 200) {
      return PaymentReceiptModel.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    }
    throw Exception(_extractErrorMessage(raw, response.statusCode));
  }

  Future<void> deleteRegistration(int registrationId) async {
    final response = await _apiClient.delete('/registrations/$registrationId');
    if (response.statusCode == 204 || response.statusCode == 200) return;
    throw Exception('Không thể xóa đăng ký (${response.statusCode})');
  }

  void dispose() => _apiClient.dispose();
}