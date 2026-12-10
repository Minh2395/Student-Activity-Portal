import '../../business/providers/auth_provider.dart';
import '../datasources/local/db_helper.dart';
import '../models/notification_item.dart';

class NotificationRepository {
  final DbHelper _dbHelper;

  NotificationRepository({DbHelper? dbHelper})
    : _dbHelper = dbHelper ?? DbHelper.instance;

  NotificationItemModel _mapItem(Map<String, Object?> row) {
    final readAtStr = row['ReadAt'] as String?;
    return NotificationItemModel(
      notificationId: row['NotificationId'] as int,
      title: row['Title'] as String,
      content: row['Content'] as String,
      createdAt: DateTime.parse(row['CreatedAt'] as String),
      isRead: (row['IsRead'] as int? ?? 0) == 1,
      readAt: readAtStr != null ? DateTime.parse(readAtStr) : null,
    );
  }

  Future<List<NotificationItemModel>> getMyNotifications() async {
    final userId = AuthProvider.instance.currentUser?.userId;
    if (userId == null) return [];

    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT n.NotificationId, n.Title, n.Content, n.CreatedAt,
             nr.IsRead, nr.ReadAt
      FROM Notifications n
      INNER JOIN NotificationRecipients nr ON n.NotificationId = nr.NotificationId
      WHERE nr.UserId = ?
      ORDER BY n.CreatedAt DESC, n.NotificationId DESC
    ''', [userId]);

    return rows.map(_mapItem).toList();
  }

  Future<List<NotificationItemModel>> getNotifications({int? userId}) async {
    final db = await _dbHelper.database;
    if (userId != null) {
      final rows = await db.rawQuery('''
        SELECT n.NotificationId, n.Title, n.Content, n.CreatedAt,
               COALESCE(nr.IsRead, 0) AS IsRead, nr.ReadAt
        FROM Notifications n
        LEFT JOIN NotificationRecipients nr
          ON n.NotificationId = nr.NotificationId AND nr.UserId = ?
        ORDER BY n.CreatedAt DESC, n.NotificationId DESC
      ''', [userId]);
      return rows.map(_mapItem).toList();
    }

    final rows = await db.rawQuery('''
      SELECT n.NotificationId, n.Title, n.Content, n.CreatedAt,
             0 AS IsRead, NULL AS ReadAt
      FROM Notifications n
      ORDER BY n.CreatedAt DESC, n.NotificationId DESC
    ''');
    return rows.map(_mapItem).toList();
  }

  Future<NotificationItemModel> createNotification({
    required String title,
    required String content,
    List<int>? userIds,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().toIso8601String();

    final notificationId = await db.transaction((txn) async {
      final id = await txn.insert('Notifications', {
        'Title': title.trim(),
        'Content': content.trim(),
        'CreatedAt': now,
      });

      List<int> targetUserIds;
      if (userIds != null && userIds.isNotEmpty) {
        targetUserIds = userIds;
      } else {
        final users = await txn.query(
          'Users',
          columns: ['UserId'],
          where: 'IsActive = 1',
        );
        targetUserIds = users.map((u) => u['UserId'] as int).toList();
      }

      for (final uid in targetUserIds.toSet()) {
        await txn.insert('NotificationRecipients', {
          'NotificationId': id,
          'UserId': uid,
          'IsRead': 0,
        });
      }
      return id;
    });

    return NotificationItemModel(
      notificationId: notificationId,
      title: title.trim(),
      content: content.trim(),
      createdAt: DateTime.parse(now),
      isRead: false,
    );
  }

  Future<NotificationItemModel> markAsRead(int notificationId) async {
    final db = await _dbHelper.database;
    final userId = AuthProvider.instance.currentUser?.userId;
    final now = DateTime.now().toIso8601String();

    if (userId != null) {
      await db.update(
        'NotificationRecipients',
        {'IsRead': 1, 'ReadAt': now},
        where: 'NotificationId = ? AND UserId = ?',
        whereArgs: [notificationId, userId],
      );
    }

    final rows = await db.query(
      'Notifications',
      where: 'NotificationId = ?',
      whereArgs: [notificationId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw Exception('Notification not found.');
    }
    final r = rows.first;
    return NotificationItemModel(
      notificationId: r['NotificationId'] as int,
      title: r['Title'] as String,
      content: r['Content'] as String,
      createdAt: DateTime.parse(r['CreatedAt'] as String),
      isRead: true,
      readAt: DateTime.parse(now),
    );
  }

  Future<void> deleteNotification(int notificationId) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete(
        'NotificationRecipients',
        where: 'NotificationId = ?',
        whereArgs: [notificationId],
      );
      await txn.delete(
        'Notifications',
        where: 'NotificationId = ?',
        whereArgs: [notificationId],
      );
    });
  }

  void dispose() {}
}
