import 'dart:convert';
import 'dart:ui';

import 'package:http/http.dart' as http;

class ApiClient {
  static String? _token;
  static VoidCallback? onUnauthorized;

  static void setToken(String? token) {
    final cleaned = token?.trim();
    _token = (cleaned == null || cleaned.isEmpty) ? null : cleaned;
  }

  final String baseUrl;
  final http.Client _client;

  ApiClient({required String baseUrl, http.Client? client})
      : baseUrl = baseUrl.replaceFirst(RegExp(r'/$'), ''),
        _client = client ?? http.Client();

  // HTTP Headers
  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
      };

  // Tạo URL cho API
  Uri _buildUri(String path, {Map<String, String>? queryParameters}) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalizedPath');

    if (queryParameters != null) {
      return uri.replace(queryParameters: queryParameters);
    }

    return uri;
  }

  http.Response _handleResponse(http.Response response) {
    if (response.statusCode == 401) {
      setToken(null);
      onUnauthorized?.call();
    }
    return response;
  }

  // GET
  Future<http.Response> get(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    final response = await _client
        .get(
          _buildUri(path, queryParameters: queryParameters),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 30));
    return _handleResponse(response);
  }

  // POST
  Future<http.Response> post(String path, {Object? body}) async {
    final response = await _client
        .post(
          _buildUri(path),
          headers: _headers,
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(const Duration(seconds: 30));
    return _handleResponse(response);
  }

  // POST Multipart
  Future<http.Response> postMultipart(
    String path,
    List<http.MultipartFile> files,
  ) async {
    final request = http.MultipartRequest('POST', _buildUri(path));
    request.files.addAll(files);
    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 30));
    return await http.Response.fromStream(streamed);
  }

  // PUT
  Future<http.Response> put(String path, {Object? body}) async {
    final response = await _client
        .put(
          _buildUri(path),
          headers: _headers,
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(const Duration(seconds: 30));
    return _handleResponse(response);
  }

  // DELETE
  Future<http.Response> delete(String path) async {
    final response = await _client
        .delete(_buildUri(path), headers: _headers)
        .timeout(const Duration(seconds: 30));
    return _handleResponse(response);
  }

  // Đóng HTTP Client
  void dispose() {
    _client.close();
  }
}