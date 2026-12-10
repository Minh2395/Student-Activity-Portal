import 'package:bcrypt/bcrypt.dart';

import '../datasources/local/db_helper.dart';
import '../models/user.dart';

class AuthResult {
  final String token;
  final UserModel user;

  AuthResult({required this.token, required this.user});
}

class AuthRepository {
  final DbHelper _dbHelper;

  AuthRepository({DbHelper? dbHelper}) : _dbHelper = dbHelper ?? DbHelper.instance;

  UserModel _mapUser(Map<String, Object?> row) {
    return UserModel(
      userId: row['UserId'] as int,
      username: row['Username'] as String,
      email: row['Email'] as String,
      fullName: row['FullName'] as String,
      phoneNumber: row['PhoneNumber'] as String?,
      role: row['Role'] as String,
      isActive: (row['IsActive'] as int) == 1,
      createdAt: DateTime.parse(row['CreatedAt'] as String),
    );
  }

  Future<AuthResult> login(String username, String password) async {
    final db = await _dbHelper.database;
    final cleanUsername = username.trim();

    final rows = await db.query(
      'Users',
      where: 'Username = ?',
      whereArgs: [cleanUsername],
      limit: 1,
    );

    if (rows.isEmpty) {
      throw Exception('Account does not exist or is inactive.');
    }

    final row = rows.first;
    if ((row['IsActive'] as int) != 1) {
      throw Exception('Account does not exist or is inactive.');
    }

    final storedHash = row['PasswordHash'] as String;
    bool isValidPassword = false;
    try {
      if (storedHash.startsWith(r'$2')) {
        isValidPassword = BCrypt.checkpw(password, storedHash);
      } else {
        isValidPassword = storedHash == password;
      }
    } catch (_) {
      isValidPassword = storedHash == password;
    }

    if (!isValidPassword) {
      throw Exception('Invalid username or password.');
    }

    final user = _mapUser(row);
    return AuthResult(token: 'local-${user.userId}', user: user);
  }

  Future<AuthResult> register({
    required String username,
    required String password,
    required String email,
    required String fullName,
    String? phoneNumber,
  }) async {
    final db = await _dbHelper.database;
    final cleanUsername = username.trim();
    final cleanEmail = email.trim();

    final existingUsername = await db.query(
      'Users',
      where: 'Username = ?',
      whereArgs: [cleanUsername],
      limit: 1,
    );
    if (existingUsername.isNotEmpty) {
      throw Exception('Username already exists.');
    }

    final existingEmail = await db.query(
      'Users',
      where: 'Email = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );
    if (existingEmail.isNotEmpty) {
      throw Exception('Email is already in use.');
    }

    final now = DateTime.now().toIso8601String();
    final hash = BCrypt.hashpw(password, BCrypt.gensalt());

    final userId = await db.insert('Users', {
      'Username': cleanUsername,
      'PasswordHash': hash,
      'Email': cleanEmail,
      'FullName': fullName.trim(),
      'PhoneNumber': phoneNumber?.trim().isEmpty == true
          ? null
          : phoneNumber?.trim(),
      'Role': 'Student',
      'IsActive': 1,
      'CreatedAt': now,
    });

    final createdRows = await db.query(
      'Users',
      where: 'UserId = ?',
      whereArgs: [userId],
      limit: 1,
    );

    final user = _mapUser(createdRows.first);
    return AuthResult(token: 'local-${user.userId}', user: user);
  }
}
