import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../business/providers/auth_provider.dart';
import '../datasources/local/db_helper.dart';
import '../models/activity.dart';

class ActivityRepository {
  final DbHelper _dbHelper;

  ActivityRepository({DbHelper? dbHelper})
    : _dbHelper = dbHelper ?? DbHelper.instance;

  Future<Directory> _getImagesDir() async {
    final dbDir = await getDatabasesPath();
    final dir = Directory(p.join(dbDir, 'activity_images'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> _deleteUnusedLocalImages(
    Database db,
    Iterable<String> paths,
  ) async {
    for (final path in paths.where((e) => e.trim().isNotEmpty).toSet()) {
      if (path.startsWith('assets/')) continue;
      final used = await db.query(
        'ActivityImages',
        where: 'ImagePath = ?',
        whereArgs: [path],
        limit: 1,
      );
      if (used.isNotEmpty) continue;
      final file = File(path);
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
    }
  }

  Future<List<String>> _getActivityImages(Database db, int activityId) async {
    final rows = await db.query(
      'ActivityImages',
      columns: ['ImagePath'],
      where: 'ActivityId = ?',
      whereArgs: [activityId],
      orderBy: 'ImageId ASC',
    );
    return rows.map((r) => r['ImagePath'] as String).toList();
  }

  ActivityModel _mapActivity(Map<String, Object?> row, List<String> images) {
    final isChargedVal = row['IsCharged'];
    final bool? isCharged = isChargedVal == null
        ? null
        : (isChargedVal as int) == 1;
    final legacyImg = row['Image'] as String?;
    final resolvedImages = images.isNotEmpty
        ? images
        : (legacyImg != null && legacyImg.isNotEmpty ? [legacyImg] : <String>[]);

    return ActivityModel(
      activityId: row['ActivityId'] as int,
      categoryId: row['CategoryId'] as int,
      categoryName: row['CategoryName'] as String?,
      organizerId: row['OrganizerId'] as int,
      activityName: row['ActivityName'] as String,
      description: row['Description'] as String?,
      image: legacyImg,
      images: resolvedImages,
      isCharged: isCharged,
      location: row['Location'] as String?,
      startTime: DateTime.parse(row['StartTime'] as String),
      endTime: DateTime.parse(row['EndTime'] as String),
      registrationDeadline: DateTime.parse(
        row['RegistrationDeadline'] as String,
      ),
      maxParticipants: row['MaxParticipants'] as int,
      currentParticipants: (row['CurrentParticipants'] as int?) ?? 0,
      status: row['Status'] as String,
      createdAt: DateTime.parse(row['CreatedAt'] as String),
    );
  }

  Future<List<ActivityModel>> getActivities({int? categoryId}) async {
    final db = await _dbHelper.database;
    final whereClause = categoryId != null ? 'WHERE a.CategoryId = ?' : '';
    final args = categoryId != null ? [categoryId] : <Object?>[];

    final rows = await db.rawQuery('''
      SELECT a.*, c.CategoryName,
        (SELECT COUNT(*) FROM Registrations r WHERE r.ActivityId = a.ActivityId AND r.Status != 'Rejected') AS CurrentParticipants
      FROM Activities a
      LEFT JOIN ActivityCategories c ON a.CategoryId = c.CategoryId
      $whereClause
      ORDER BY a.StartTime DESC
    ''', args);

    final result = <ActivityModel>[];
    for (final row in rows) {
      final images = await _getActivityImages(db, row['ActivityId'] as int);
      result.add(_mapActivity(row, images));
    }
    return result;
  }

  Future<ActivityModel> getActivityById(int id) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT a.*, c.CategoryName,
        (SELECT COUNT(*) FROM Registrations r WHERE r.ActivityId = a.ActivityId AND r.Status != 'Rejected') AS CurrentParticipants
      FROM Activities a
      LEFT JOIN ActivityCategories c ON a.CategoryId = c.CategoryId
      WHERE a.ActivityId = ?
      LIMIT 1
    ''', [id]);

    if (rows.isEmpty) {
      throw Exception('Activity not found.');
    }
    final images = await _getActivityImages(db, id);
    return _mapActivity(rows.first, images);
  }

  Future<List<String>> uploadImages(
    List<({String name, String? path, List<int>? bytes})> files,
  ) async {
    if (files.isEmpty) return const [];
    final dir = await _getImagesDir();
    final savedPaths = <String>[];

    for (final f in files) {
      final safeName = p.basename(f.name.isEmpty ? 'image.png' : f.name);
      var targetName = safeName;
      var targetPath = p.join(dir.path, targetName);
      var suffix = DateTime.now().microsecondsSinceEpoch;
      while (await File(targetPath).exists()) {
        targetName =
            '${p.basenameWithoutExtension(safeName)}_$suffix${p.extension(safeName)}';
        targetPath = p.join(dir.path, targetName);
        suffix++;
      }

      if (f.bytes != null) {
        await File(targetPath).writeAsBytes(f.bytes!);
        savedPaths.add(targetPath);
      } else if (f.path != null) {
        final src = File(f.path!);
        if (await src.exists()) {
          await src.copy(targetPath);
          savedPaths.add(targetPath);
        }
      }
    }
    return savedPaths;
  }

  Future<void> deleteUploadedImage(String path) async {
    if (path.trim().isEmpty || path.startsWith('assets/')) return;
    final db = await _dbHelper.database;
    await _deleteUnusedLocalImages(db, [path]);
  }

  Future<ActivityModel> createActivity({
    required int categoryId,
    required String activityName,
    String? description,
    List<String>? images,
    bool? isCharged,
    String? location,
    required DateTime startTime,
    required DateTime endTime,
    required DateTime registrationDeadline,
    required int maxParticipants,
    String status = 'Published',
  }) async {
    final db = await _dbHelper.database;
    final cleanImages = (images ?? const <String>[])
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();

    final organizerId = AuthProvider.instance.currentUser?.userId ?? 1;
    final now = DateTime.now().toIso8601String();

    final activityId = await db.transaction((txn) async {
      final id = await txn.insert('Activities', {
        'CategoryId': categoryId,
        'OrganizerId': organizerId,
        'ActivityName': activityName.trim(),
        'Description': description?.trim().isEmpty == true
            ? null
            : description?.trim(),
        'Image': cleanImages.isNotEmpty ? cleanImages.first : null,
        'IsCharged': isCharged == null ? null : (isCharged ? 1 : 0),
        'Location': location?.trim().isEmpty == true ? null : location?.trim(),
        'StartTime': startTime.toIso8601String(),
        'EndTime': endTime.toIso8601String(),
        'RegistrationDeadline': registrationDeadline.toIso8601String(),
        'MaxParticipants': maxParticipants,
        'Status': status.trim().isEmpty ? 'Published' : status.trim(),
        'CreatedAt': now,
      });

      for (final imgPath in cleanImages) {
        await txn.insert('ActivityImages', {
          'ActivityId': id,
          'ImagePath': imgPath,
          'CreatedAt': now,
        });
      }
      return id;
    });

    return getActivityById(activityId);
  }

  Future<ActivityModel> updateActivity({
    required int activityId,
    required int categoryId,
    required String activityName,
    String? description,
    List<String>? images,
    bool? isCharged,
    String? location,
    required DateTime startTime,
    required DateTime endTime,
    required DateTime registrationDeadline,
    required int maxParticipants,
    String status = 'Published',
  }) async {
    final db = await _dbHelper.database;
    final existingImages = await _getActivityImages(db, activityId);
    final now = DateTime.now().toIso8601String();
    List<String> removedPaths = const [];

    await db.transaction((txn) async {
      final updateValues = <String, Object?>{
        'CategoryId': categoryId,
        'ActivityName': activityName.trim(),
        'Description': description?.trim().isEmpty == true
            ? null
            : description?.trim(),
        'IsCharged': isCharged == null ? null : (isCharged ? 1 : 0),
        'Location': location?.trim().isEmpty == true ? null : location?.trim(),
        'StartTime': startTime.toIso8601String(),
        'EndTime': endTime.toIso8601String(),
        'RegistrationDeadline': registrationDeadline.toIso8601String(),
        'MaxParticipants': maxParticipants,
        'Status': status.trim(),
      };

      if (images != null) {
        final cleanImages = images
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList();
        removedPaths = existingImages
            .where((p) => !cleanImages.contains(p))
            .toList();
        updateValues['Image'] =
            cleanImages.isNotEmpty ? cleanImages.first : null;

        await txn.delete(
          'ActivityImages',
          where: 'ActivityId = ?',
          whereArgs: [activityId],
        );
        for (final imgPath in cleanImages) {
          await txn.insert('ActivityImages', {
            'ActivityId': activityId,
            'ImagePath': imgPath,
            'CreatedAt': now,
          });
        }
      }

      await txn.update(
        'Activities',
        updateValues,
        where: 'ActivityId = ?',
        whereArgs: [activityId],
      );
    });

    await _deleteUnusedLocalImages(db, removedPaths);
    return getActivityById(activityId);
  }

  Future<void> deleteActivity(int activityId) async {
    final db = await _dbHelper.database;
    final existingImages = await _getActivityImages(db, activityId);
    final rows = await db.query(
      'Activities',
      columns: ['Image'],
      where: 'ActivityId = ?',
      whereArgs: [activityId],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      final legacy = rows.first['Image'] as String?;
      if (legacy != null && legacy.isNotEmpty && !existingImages.contains(legacy)) {
        existingImages.add(legacy);
      }
    }

    await db.transaction((txn) async {
      await txn.delete(
        'ActivityImages',
        where: 'ActivityId = ?',
        whereArgs: [activityId],
      );
      await txn.delete(
        'Registrations',
        where: 'ActivityId = ?',
        whereArgs: [activityId],
      );
      await txn.delete(
        'Activities',
        where: 'ActivityId = ?',
        whereArgs: [activityId],
      );
    });

    await _deleteUnusedLocalImages(db, existingImages);
  }

  void dispose() {}
}
