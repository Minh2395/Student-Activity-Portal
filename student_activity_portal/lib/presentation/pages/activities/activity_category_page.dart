import 'package:flutter/material.dart';

import '../../../business/providers/activity_provider.dart';
import '../../../data/models/activity_category.dart';

class ActivityCategoryPage extends StatefulWidget {
  final ActivityProvider activityProvider;

  const ActivityCategoryPage({super.key, required this.activityProvider});

  @override
  State<ActivityCategoryPage> createState() => _ActivityCategoryPageState();
}

class _ActivityCategoryPageState extends State<ActivityCategoryPage> {
  Future<void> _showCategoryDialog({ActivityCategoryModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.categoryName ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          existing == null ? 'Thêm danh mục' : 'Cập nhật danh mục',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Tên danh mục'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Mô tả'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );

    if (saved != true || !mounted) return;
    final name = nameCtrl.text.trim();
    if (name.isEmpty) return;

    final ok = existing == null
        ? await widget.activityProvider.createCategory(
            name,
            descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
          )
        : await widget.activityProvider.updateCategory(
            existing.categoryId,
            name,
            descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
          );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Lưu danh mục thành công.'
              : widget.activityProvider.errorMessage ?? 'Lỗi lưu danh mục.',
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  Future<void> _deleteCategory(ActivityCategoryModel category) async {
    final ok = await widget.activityProvider.deleteCategory(
      category.categoryId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đã xóa danh mục ${category.categoryName}.'
              : widget.activityProvider.errorMessage ?? 'Không thể xóa danh mục.',
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Danh mục hoạt động')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add_category_fab',
        onPressed: () => _showCategoryDialog(),
        child: const Icon(Icons.add),
      ),
      body: AnimatedBuilder(
        animation: widget.activityProvider,
        builder: (context, _) {
          final categories = widget.activityProvider.categories;
          if (categories.isEmpty) {
            return const Center(child: Text('Chưa có danh mục nào.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = categories[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.category, color: Colors.blue),
                  title: Text(item.categoryName),
                  subtitle: item.description != null
                      ? Text(item.description!)
                      : null,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _showCategoryDialog(existing: item),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteCategory(item),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
