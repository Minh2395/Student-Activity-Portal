import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/remote/api_client.dart';
import '../../data/models/user.dart';
import '../../data/repositories/auth_repository.dart';

class SavedAccount {
  final String username;
  final String password;

  const SavedAccount({
    required this.username,
    required this.password,
  });

  Map<String, dynamic> toJson() => {
        'username': username,
        'password': password,
      };

  factory SavedAccount.fromJson(Map<String, dynamic> json) => SavedAccount(
        username: (json['username'] ?? '').toString(),
        password: (json['password'] ?? '').toString(),
      );
}

class AuthProvider extends ChangeNotifier {
  static const String _keyRememberMe = 'auth_remember_me';
  static const String _keySavedAccounts = 'auth_saved_accounts';

  static final AuthProvider instance = AuthProvider._internal();
  AuthProvider._internal() {
    ApiClient.onUnauthorized = handleUnauthorized;
  }

  final AuthRepository _authRepository = AuthRepository();

  UserModel? _currentUser;
  String? _token;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  String? get token => _token;
  bool get isAuthenticated =>
      _token != null && _token!.isNotEmpty && _currentUser != null;
  bool get isAdmin => _currentUser?.role.toLowerCase() == 'admin';
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  @visibleForTesting
  void setSessionForTest(UserModel? user, String? token) {
    _currentUser = user;
    _token = token;
    ApiClient.setToken(token);
    notifyListeners();
  }

  Future<bool> getRememberMePreference() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyRememberMe) ?? true;
  }

  Future<List<SavedAccount>> loadSavedAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keySavedAccounts);
    if (raw == null || raw.trim().isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => SavedAccount.fromJson(Map<String, dynamic>.from(e as Map)))
          .where((acc) => acc.username.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> removeSavedAccount(String username) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await loadSavedAccounts();
    list.removeWhere(
      (item) => item.username.toLowerCase() == username.toLowerCase(),
    );
    await prefs.setString(
      _keySavedAccounts,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistCredentials({
    required String username,
    required String password,
    required bool rememberMe,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyRememberMe, rememberMe);

    if (!rememberMe) return;

    final list = await loadSavedAccounts();
    list.removeWhere(
      (item) => item.username.toLowerCase() == username.toLowerCase(),
    );
    list.insert(0, SavedAccount(username: username, password: password));

    if (list.length > 5) {
      list.removeRange(5, list.length);
    }

    await prefs.setString(
      _keySavedAccounts,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString('auth_token');
    final savedUser = prefs.getString('auth_user');

    if (savedToken != null &&
        savedToken.trim().isNotEmpty &&
        savedUser != null &&
        savedUser.trim().isNotEmpty) {
      _token = savedToken.trim();
      _currentUser = UserModel.fromJson(jsonDecode(savedUser));
      ApiClient.setToken(_token);
      notifyListeners();
    }
  }

  Future<bool> login(
    String username,
    String password, {
    bool rememberMe = false,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final cleanUsername = username.trim();
      final result = await _authRepository.login(cleanUsername, password);
      await _saveSession(result.token, result.user);
      await _persistCredentials(
        username: cleanUsername,
        password: password,
        rememberMe: rememberMe,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _token = null;
    _currentUser = null;
    ApiClient.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('auth_user');
    notifyListeners();
  }

  Future<void> handleUnauthorized() async {
    await logout();
    _errorMessage = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
    notifyListeners();
  }

  Future<void> _saveSession(String token, UserModel user) async {
    final cleanedToken = token.trim();
    _token = cleanedToken;
    _currentUser = user;
    ApiClient.setToken(cleanedToken);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', cleanedToken);
    await prefs.setString('auth_user', jsonEncode(user.toJson()));
  }

  Future<bool> register({
    required String username,
    required String password,
    required String email,
    required String fullName,
    String? phoneNumber,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authRepository.register(
        username: username,
        password: password,
        email: email,
        fullName: fullName,
        phoneNumber: phoneNumber,
      );
      await _saveSession(result.token, result.user);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}