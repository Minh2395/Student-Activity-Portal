import 'dart:math';

import '../../business/providers/auth_provider.dart';
import '../datasources/local/db_helper.dart';
import '../models/payment_receipt.dart';
import '../models/registration.dart';

class RegistrationRepository {
  final DbHelper _dbHelper;

  RegistrationRepository({DbHelper? dbHelper})
    : _dbHelper = dbHelper ?? DbHelper.instance;

  static const _allowedStatuses = {
    'Pending',
    'Approved',
    'Rejected',
    'Attended',
  };

  RegistrationModel _mapRegistration(Map<String, Object?> row) {
    final isChargedVal = row['IsCharged'];
    return RegistrationModel(
      registrationId: row['RegistrationId'] as int,
      studentId: row['StudentId'] as int,
      studentCode: row['StudentCode'] as String?,
      studentName: row['StudentName'] as String?,
      activityId: row['ActivityId'] as int,
      activityName: row['ActivityName'] as String?,
      registeredAt: DateTime.parse(row['RegisteredAt'] as String),
      status: row['Status'] as String,
      isPayed: (row['isPayed'] as int? ?? 0) == 1,
      isCharged: isChargedVal == null ? null : (isChargedVal as int) == 1,
    );
  }

  Future<RegistrationModel> _getById(int id) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT r.RegistrationId, r.StudentId, s.StudentCode, u.FullName AS StudentName,
             r.ActivityId, a.ActivityName, r.RegisteredAt, r.Status, r.isPayed, a.IsCharged
      FROM Registrations r
      INNER JOIN Students s ON r.StudentId = s.StudentId
      INNER JOIN Users u ON s.UserId = u.UserId
      INNER JOIN Activities a ON r.ActivityId = a.ActivityId
      WHERE r.RegistrationId = ?
      LIMIT 1
    ''', [id]);
    if (rows.isEmpty) {
      throw Exception('Registration not found.');
    }
    return _mapRegistration(rows.first);
  }

  Future<List<RegistrationModel>> getRegistrations({
    int? studentId,
    int? activityId,
  }) async {
    final db = await _dbHelper.database;
    final whereParts = <String>[];
    final args = <Object?>[];

    final currentUser = AuthProvider.instance.currentUser;
    if (currentUser != null && !AuthProvider.instance.isAdmin) {
      whereParts.add('s.UserId = ?');
      args.add(currentUser.userId);
    } else if (studentId != null) {
      whereParts.add('r.StudentId = ?');
      args.add(studentId);
    }

    if (activityId != null) {
      whereParts.add('r.ActivityId = ?');
      args.add(activityId);
    }

    final whereClause = whereParts.isEmpty
        ? ''
        : 'WHERE ${whereParts.join(' AND ')}';

    final rows = await db.rawQuery('''
      SELECT r.RegistrationId, r.StudentId, s.StudentCode, u.FullName AS StudentName,
             r.ActivityId, a.ActivityName, r.RegisteredAt, r.Status, r.isPayed, a.IsCharged
      FROM Registrations r
      INNER JOIN Students s ON r.StudentId = s.StudentId
      INNER JOIN Users u ON s.UserId = u.UserId
      INNER JOIN Activities a ON r.ActivityId = a.ActivityId
      $whereClause
      ORDER BY r.RegisteredAt DESC
    ''', args);

    return rows.map(_mapRegistration).toList();
  }

  Future<RegistrationModel> register({
    required int studentId,
    required int activityId,
  }) async {
    final db = await _dbHelper.database;
    final actRows = await db.query(
      'Activities',
      where: 'ActivityId = ?',
      whereArgs: [activityId],
      limit: 1,
    );
    if (actRows.isEmpty) {
      throw Exception('Activity not found.');
    }
    final maxParticipants = actRows.first['MaxParticipants'] as int;

    final studentRows = await db.query(
      'Students',
      where: 'StudentId = ?',
      whereArgs: [studentId],
      limit: 1,
    );
    if (studentRows.isEmpty) {
      throw Exception('Student not found.');
    }

    final exists = await db.query(
      'Registrations',
      where: 'StudentId = ? AND ActivityId = ?',
      whereArgs: [studentId, activityId],
      limit: 1,
    );
    if (exists.isNotEmpty) {
      throw Exception('Student is already registered for this activity.');
    }

    final countRows = await db.rawQuery(
      "SELECT COUNT(*) AS cnt FROM Registrations WHERE ActivityId = ? AND Status != 'Rejected'",
      [activityId],
    );
    final activeCount = (countRows.first['cnt'] as int?) ?? 0;
    if (activeCount >= maxParticipants) {
      throw Exception('Activity has reached maximum participants.');
    }

    final id = await db.insert('Registrations', {
      'StudentId': studentId,
      'ActivityId': activityId,
      'RegisteredAt': DateTime.now().toIso8601String(),
      'Status': 'Pending',
      'isPayed': 0,
    });

    return _getById(id);
  }

  Future<RegistrationModel> registerForCurrentUser({
    required int activityId,
    int? userId,
  }) async {
    final resolvedUserId =
        AuthProvider.instance.currentUser?.userId ?? userId;
    if (resolvedUserId == null) {
      throw Exception('Unable to identify current logged-in user.');
    }

    final db = await _dbHelper.database;
    var studentRows = await db.query(
      'Students',
      where: 'UserId = ?',
      whereArgs: [resolvedUserId],
      limit: 1,
    );

    int studentId;
    if (studentRows.isEmpty) {
      final userRows = await db.query(
        'Users',
        where: 'UserId = ?',
        whereArgs: [resolvedUserId],
        limit: 1,
      );
      if (userRows.isEmpty) {
        throw Exception('User account not found.');
      }
      studentId = await db.insert('Students', {
        'UserId': resolvedUserId,
        'StudentCode': 'SV${resolvedUserId.toString().padLeft(5, '0')}',
      });
    } else {
      studentId = studentRows.first['StudentId'] as int;
    }

    return register(studentId: studentId, activityId: activityId);
  }

  Future<RegistrationModel> updateStatus({
    required int registrationId,
    required String status,
  }) async {
    final trimmed = status.trim();
    if (!_allowedStatuses.contains(trimmed)) {
      throw Exception(
        'Invalid status. Allowed: Pending, Approved, Rejected, Attended.',
      );
    }

    final db = await _dbHelper.database;
    final count = await db.update(
      'Registrations',
      {'Status': trimmed},
      where: 'RegistrationId = ?',
      whereArgs: [registrationId],
    );
    if (count == 0) {
      throw Exception('Registration not found.');
    }
    return _getById(registrationId);
  }

  Future<PaymentReceiptModel> simulatePayment(int registrationId) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT r.RegistrationId, r.Status, r.isPayed, a.IsCharged
      FROM Registrations r
      INNER JOIN Activities a ON r.ActivityId = a.ActivityId
      WHERE r.RegistrationId = ?
      LIMIT 1
    ''', [registrationId]);

    if (rows.isEmpty) {
      throw Exception('Registration not found.');
    }

    final row = rows.first;
    if ((row['IsCharged'] as int? ?? 0) != 1) {
      throw Exception('This activity is free and does not require payment.');
    }
    if ((row['Status'] as String) == 'Rejected') {
      throw Exception('Cannot pay for a rejected registration.');
    }
    if ((row['isPayed'] as int? ?? 0) == 1) {
      throw Exception('This registration has already been paid.');
    }

    await db.update(
      'Registrations',
      {'isPayed': 1},
      where: 'RegistrationId = ?',
      whereArgs: [registrationId],
    );

    final rng = Random.secure();
    final suffix = List.generate(
      12,
      (_) => rng.nextInt(16).toRadixString(16).toUpperCase(),
    ).join();

    return PaymentReceiptModel(
      registrationId: registrationId,
      status: row['Status'] as String,
      isPayed: true,
      paymentMethod: 'VietQR',
      transactionCode: 'SIM-$suffix',
      paidAt: DateTime.now(),
    );
  }

  Future<void> deleteRegistration(int registrationId) async {
    final db = await _dbHelper.database;
    final count = await db.delete(
      'Registrations',
      where: 'RegistrationId = ?',
      whereArgs: [registrationId],
    );
    if (count == 0) {
      throw Exception('Registration not found.');
    }
  }

  void dispose() {}
}
