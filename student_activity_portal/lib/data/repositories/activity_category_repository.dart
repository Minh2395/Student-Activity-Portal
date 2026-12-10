import '../datasources/local/db_helper.dart';
import '../models/activity_category.dart';

class ActivityCategoryRepository {
  final DbHelper _dbHelper;

  ActivityCategoryRepository({DbHelper? dbHelper})
    : _dbHelper = dbHelper ?? DbHelper.instance;

  ActivityCategoryModel _mapCategory(Map<String, Object?> row) {
    return ActivityCategoryModel(
      categoryId: row['CategoryId'] as int,
      categoryName: row['CategoryName'] as String,
      description: row['Description'] as String?,
    );
  }

  Future<List<ActivityCategoryModel>> getCategories() async {
    final db = await _dbHelper.database;
    final rows = await db.query('ActivityCategories', orderBy: 'CategoryId ASC');
    return rows.map(_mapCategory).toList();
  }

  Future<ActivityCategoryModel> createCategory({
    required String categoryName,
    String? description,
  }) async {
    final db = await _dbHelper.database;
    final cleanName = categoryName.trim();
    final existing = await db.query(
      'ActivityCategories',
      where: 'CategoryName = ?',
      whereArgs: [cleanName],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw Exception('Category name already exists.');
    }

    final id = await db.insert('ActivityCategories', {
      'CategoryName': cleanName,
      'Description': description?.trim(),
    });
    final rows = await db.query(
      'ActivityCategories',
      where: 'CategoryId = ?',
      whereArgs: [id],
      limit: 1,
    );
    return _mapCategory(rows.first);
  }

  Future<ActivityCategoryModel> updateCategory({
    required int categoryId,
    required String categoryName,
    String? description,
  }) async {
    final db = await _dbHelper.database;
    final count = await db.update(
      'ActivityCategories',
      {
        'CategoryName': categoryName.trim(),
        'Description': description?.trim(),
      },
      where: 'CategoryId = ?',
      whereArgs: [categoryId],
    );
    if (count == 0) {
      throw Exception('Category not found.');
    }
    final rows = await db.query(
      'ActivityCategories',
      where: 'CategoryId = ?',
      whereArgs: [categoryId],
      limit: 1,
    );
    return _mapCategory(rows.first);
  }

  Future<void> deleteCategory(int categoryId) async {
    final db = await _dbHelper.database;
    final used = await db.query(
      'Activities',
      where: 'CategoryId = ?',
      whereArgs: [categoryId],
      limit: 1,
    );
    if (used.isNotEmpty) {
      throw Exception('Cannot delete category because it has activities.');
    }
    await db.delete(
      'ActivityCategories',
      where: 'CategoryId = ?',
      whereArgs: [categoryId],
    );
  }

  void dispose() {}
}
