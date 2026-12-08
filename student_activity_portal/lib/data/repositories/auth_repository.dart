import 'dart:convert';

import '../datasources/remote/api_client.dart';
import '../datasources/remote/api_config.dart';
import '../models/user.dart';

class AuthResult {
  final String token;
  final UserModel user;

  AuthResult({required this.token, required this.user});
}

class AuthRepository {
  final ApiClient _apiClient;

  AuthRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient(baseUrl: ApiConfig.baseUrl);

  Future<AuthResult> login(String username, String password) async {
    final response = await _apiClient.post(
      '/auth/login',
      body: {'username': username, 'password': password},
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) {
      return AuthResult(
        token: data['token'] as String,
        user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
      );
    }

    throw Exception(data['message'] ?? 'Đăng nhập thất bại');
  }

  Future<AuthResult> register({
    required String username,
    required String password,
    required String email,
    required String fullName,
    String? phoneNumber,
  }) async {
    final response = await _apiClient.post(
      '/auth/register',
      body: {
        'username': username,
        'password': password,
        'email': email,
        'fullName': fullName,
        if (phoneNumber != null && phoneNumber.isNotEmpty)
          'phoneNumber': phoneNumber,
      },
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return AuthResult(
        token: data['token'] as String,
        user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
      );
    }

    throw Exception(data['message'] ?? 'Đăng ký thất bại');
  }
}