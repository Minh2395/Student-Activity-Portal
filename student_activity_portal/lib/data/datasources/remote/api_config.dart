import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5157/api';
    }
    return 'http://localhost:5157/api';
  }

  static String get serverOrigin =>
      baseUrl.replaceFirst(RegExp(r'/api/?$'), '');

  static String imageUrl(String path) =>
      '$serverOrigin/${path.replaceFirst(RegExp(r'^/'), '')}';
}
