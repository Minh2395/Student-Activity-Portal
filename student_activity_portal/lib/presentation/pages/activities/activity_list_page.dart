import 'package:flutter/material.dart';

import '../../../business/providers/activity_provider.dart';
import '../../../business/providers/auth_provider.dart';
import '../../../data/models/activity.dart';
import '../../widgets/activity_image_view.dart';
import 'activity_category_page.dart';
import 'activity_detail_page.dart';
import 'add_activity_page.dart';
import 'registration_list_page.dart';

class ActivityListPage extends StatefulWidget {
  const ActivityListPage({super.key});

  @override
  State<ActivityListPage> createState() => _ActivityListPageState();
}

class _ActivityListPageState extends State<ActivityListPage> {
  late final ActivityProvider _provider;
  final ScrollController _categoryScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _provider = ActivityProvider();
    _provider.loadInitial();
  }

  @override
  void dispose() {
    _categoryScrollController.dispose();
    _provider.dispose();
    super.dispose();
  }

  Future<void> _openAddActivity() async {
    if (!AuthProvider.instance.isAdmin) return;

    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddActivityPage(activityProvider: _provider),
      ),
    );
    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Activity created successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _openDetails(ActivityModel activity) async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ActivityDetailPage(
          activity: activity,
          activityProvider: _provider,
        ),
      ),
    );
    if (deleted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Activity deleted.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AuthProvider.instance,
      builder: (context, _) {
        final isAdmin = AuthProvider.instance.isAdmin;

        return Scaffold(
          appBar: AppBar(
            title: const Text('IT Faculty Activities'),
            actions: [
              IconButton(
                tooltip: 'Activity Categories',
                icon: const Icon(Icons.category),
                onPressed: () async {
                  final selectedCategoryId = await Navigator.push<int?>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ActivityCategoryPage(activityProvider: _provider),
                    ),
                  );
                  if (selectedCategoryId != null && mounted) {
                    await _provider.selectCategory(selectedCategoryId);
                  }
                },
              ),
              IconButton(
                tooltip: isAdmin ? 'Manage Registrations' : 'My Registrations',
                icon: const Icon(Icons.assignment_turned_in),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          RegistrationListPage(activityProvider: _provider),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
                onPressed: () => _provider.loadInitial(),
              ),
            ],
          ),
          floatingActionButton: isAdmin
              ? FloatingActionButton(
                  heroTag: 'add_activity_fab',
                  onPressed: _openAddActivity,
                  child: const Icon(Icons.add),
                )
              : null,
          body: AnimatedBuilder(
            animation: _provider,
            builder: (context, _) {
              return Column(
                children: [
                  if (_provider.categories.isNotEmpty)
                    Scrollbar(
                      controller: _categoryScrollController,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        controller: _categoryScrollController,
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                        child: Wrap(
                          spacing: 8,
                          children: [
                            FilterChip(
                              label: const Text('All'),
                              selected: _provider.selectedCategoryId == null,
                              onSelected: (_) => _provider.selectCategory(null),
                            ),
                            ..._provider.categories.map(
                              (cat) => FilterChip(
                                label: Text(cat.categoryName),
                                selected:
                                    _provider.selectedCategoryId ==
                                    cat.categoryId,
                                onSelected: (selected) =>
                                    _provider.selectCategory(
                                      selected ? cat.categoryId : null,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Expanded(child: _buildBody()),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    if (_provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_provider.errorMessage != null && _provider.activities.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _provider.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _provider.loadInitial,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_provider.activities.isEmpty) {
      return const Center(child: Text('No activities found.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: _provider.activities.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = _provider.activities[index];
        final chargeLabel = item.isCharged == null
            ? ''
            : (item.isCharged! ? ' • Paid' : ' • Free');
        return Card(
          child: ListTile(
            leading: item.images.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: ActivityImageView(
                      path: item.images.first,
                      width: 40,
                      height: 40,
                      fallback: const CircleAvatar(child: Icon(Icons.event)),
                    ),
                  )
                : const CircleAvatar(child: Icon(Icons.event)),
            title: Text(item.activityName),
            subtitle: Text(
              '${item.categoryName ?? ''}'
              '${item.location != null ? ' • ${item.location}' : ''}'
              '$chargeLabel\n'
              'Slots: ${item.currentParticipants}/${item.maxParticipants} • ${item.status}',
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openDetails(item),
          ),
        );
      },
    );
  }
}