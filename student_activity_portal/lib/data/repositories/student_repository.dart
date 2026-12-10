import 'package:bcrypt/bcrypt.dart';

import '../datasources/local/db_helper.dart';
import '../models/student.dart';

class StudentRepository {
  final DbHelper _dbHelper;

  StudentRepository({DbHelper? dbHelper})
    : _dbHelper = dbHelper ?? DbHelper.instance;

  StudentModel _mapStudent(Map<String, Object?> row) {
    return StudentModel(
      studentId: row['StudentId'] as int,
      userId: row['UserId'] as int,
      username: row['Username'] as String,
      email: row['Email'] as String,
      fullName: row['FullName'] as String,
      phoneNumber: row['PhoneNumber'] as String?,
      studentCode: row['StudentCode'] as String,
      className: row['ClassName'] as String?,
      major: row['Major'] as String?,
      isActive: (row['IsActive'] as int) == 1,
      createdAt: DateTime.parse(row['CreatedAt'] as String),
    );
  }

  Future<List<StudentModel>> getStudents() async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT s.StudentId, s.UserId, s.StudentCode, s.ClassName, s.Major,
             u.Username, u.Email, u.FullName, u.PhoneNumber, u.IsActive, u.CreatedAt
      FROM Students s
      INNER JOIN Users u ON s.UserId = u.UserId
      ORDER BY s.StudentId DESC
    ''');
    return rows.map(_mapStudent).toList();
  }

  Future<StudentModel> getStudentById(int id) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT s.StudentId, s.UserId, s.StudentCode, s.ClassName, s.Major,
             u.Username, u.Email, u.FullName, u.PhoneNumber, u.IsActive, u.CreatedAt
      FROM Students s
      INNER JOIN Users u ON s.UserId = u.UserId
      WHERE s.StudentId = ?
      LIMIT 1
    ''', [id]);
    if (rows.isEmpty) {
      throw Exception('Student not found.');
    }
    return _mapStudent(rows.first);
  }

  Future<StudentModel> createStudent({
    required String username,
    required String password,
    required String fullName,
    required String email,
    String? phoneNumber,
    required String studentCode,
    String? className,
    String? major,
  }) async {
    final db = await _dbHelper.database;
    final cleanUsername = username.trim();
    final cleanEmail = email.trim();
    final cleanCode = studentCode.trim();

    if ((await db.query('Users', where: 'Username = ?', whereArgs: [cleanUsername], limit: 1)).isNotEmpty) {
      throw Exception('Username already exists.');
    }
    if ((await db.query('Users', where: 'Email = ?', whereArgs: [cleanEmail], limit: 1)).isNotEmpty) {
      throw Exception('Email is already in use.');
    }
    if ((await db.query('Students', where: 'StudentCode = ?', whereArgs: [cleanCode], limit: 1)).isNotEmpty) {
      throw Exception('Student code already exists.');
    }

    final now = DateTime.now().toIso8601String();
    final hash = BCrypt.hashpw(password, BCrypt.gensalt());

    final studentId = await db.transaction((txn) async {
      final userId = await txn.insert('Users', {
        'Username': cleanUsername,
        'PasswordHash': hash,
        'Email': cleanEmail,
        'FullName': fullName.trim(),
        'PhoneNumber': phoneNumber?.trim().isEmpty == true ? null : phoneNumber?.trim(),
        'Role': 'Student',
        'IsActive': 1,
        'CreatedAt': now,
      });

      return await txn.insert('Students', {
        'UserId': userId,
        'StudentCode': cleanCode,
        'ClassName': className?.trim().isEmpty == true ? null : className?.trim(),
        'Major': major?.trim().isEmpty == true ? null : major?.trim(),
      });
    });

    return getStudentById(studentId);
  }

  Future<void> deleteStudent(int id) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'Students',
      where: 'StudentId = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw Exception('Student not found.');
    }
    final userId = rows.first['UserId'] as int;

    await db.transaction((txn) async {
      await txn.delete('Registrations', where: 'StudentId = ?', whereArgs: [id]);
      await txn.delete('NotificationRecipients', where: 'UserId = ?', whereArgs: [userId]);
      await txn.delete('Students', where: 'StudentId = ?', whereArgs: [id]);
      await txn.delete('Users', where: 'UserId = ?', whereArgs: [userId]);
    });
  }

  Future<void> updateStudent({
    required int id,
    required String fullName,
    required String email,
    String? phoneNumber,
    String? className,
    String? major,
  }) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'Students',
      where: 'StudentId = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw Exception('Student not found.');
    }
    final userId = rows.first['UserId'] as int;

    await db.transaction((txn) async {
      await txn.update(
        'Users',
        {
          'FullName': fullName.trim(),
          'Email': email.trim(),
          'PhoneNumber': phoneNumber?.trim().isEmpty == true ? null : phoneNumber?.trim(),
        },
        where: 'UserId = ?',
        whereArgs: [userId],
      );

      await txn.update(
        'Students',
        {
          'ClassName': className?.trim().isEmpty == true ? null : className?.trim(),
          'Major': major?.trim().isEmpty == true ? null : major?.trim(),
        },
        where: 'StudentId = ?',
        whereArgs: [id],
      );
    });
  }

  void dispose() {}
}
