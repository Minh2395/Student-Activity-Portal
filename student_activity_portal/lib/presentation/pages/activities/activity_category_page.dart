import 'package:flutter/material.dart';

import '../../../business/providers/activity_provider.dart';
import '../../../business/providers/auth_provider.dart';
import '../../../data/models/activity_category.dart';

class ActivityCategoryPage extends StatefulWidget {
  final ActivityProvider activityProvider;

  const ActivityCategoryPage({super.key, required this.activityProvider});

  @override
  State<ActivityCategoryPage> createState() => _ActivityCategoryPageState();
}

class _ActivityCategoryPageState extends State<ActivityCategoryPage> {
  Future<void> _showCategoryDialog({ActivityCategoryModel? existing}) async {
    if (!AuthProvider.instance.isAdmin) return;

    final nameCtrl = TextEditingController(text: existing?.categoryName ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          existing == null ? 'Add Category' : 'Update Category',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Category Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    final name = nameCtrl.text.trim();
    final desc = descCtrl.text.trim();
    nameCtrl.dispose();
    descCtrl.dispose();

    if (saved != true || !mounted) return;
    if (name.isEmpty) return;

    final ok = existing == null
        ? await widget.activityProvider.createCategory(
            name,
            desc.isEmpty ? null : desc,
          )
        : await widget.activityProvider.updateCategory(
            existing.categoryId,
            name,
            desc.isEmpty ? null : desc,
          );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Category saved successfully.'
              : widget.activityProvider.errorMessage ?? 'Failed to save category.',
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  Future<void> _deleteCategory(ActivityCategoryModel category) async {
    if (!AuthProvider.instance.isAdmin) return;

    final ok = await widget.activityProvider.deleteCategory(
      category.categoryId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Deleted category ${category.categoryName}.'
              : widget.activityProvider.errorMessage ?? 'Could not delete category.',
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AuthProvider.instance,
      builder: (context, _) {
        final isAdmin = AuthProvider.instance.isAdmin;

        return Scaffold(
          appBar: AppBar(title: const Text('Activity Categories')),
          floatingActionButton: isAdmin
              ? FloatingActionButton(
                  heroTag: 'add_category_fab',
                  onPressed: () => _showCategoryDialog(),
                  child: const Icon(Icons.add),
                )
              : null,
          body: AnimatedBuilder(
            animation: widget.activityProvider,
            builder: (context, _) {
              final categories = widget.activityProvider.categories;
              if (categories.isEmpty) {
                return const Center(child: Text('No categories found.'));
              }
              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = categories[index];
                  return Card(
                    child: ListTile(
                      onTap: () => Navigator.pop(context, item.categoryId),
                      leading: const Icon(Icons.category, color: Colors.blue),
                      title: Text(item.categoryName),
                      subtitle: item.description != null
                          ? Text(item.description!)
                          : null,
                      trailing: isAdmin
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () =>
                                      _showCategoryDialog(existing: item),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => _deleteCategory(item),
                                ),
                              ],
                            )
                          : null,
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}