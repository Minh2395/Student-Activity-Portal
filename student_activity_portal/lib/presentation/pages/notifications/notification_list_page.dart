import 'package:flutter/material.dart';

import '../../../business/providers/auth_provider.dart';
import '../../../business/providers/notification_provider.dart';
import '../../../data/models/notification_item.dart';
import 'add_notification_page.dart';

class NotificationListPage extends StatefulWidget {
  final NotificationProvider? notificationProvider;
  final bool? canManageOverride;

  const NotificationListPage({
    super.key,
    this.notificationProvider,
    this.canManageOverride,
  });

  @override
  State<NotificationListPage> createState() => _NotificationListPageState();
}

class _NotificationListPageState extends State<NotificationListPage> {
  late final NotificationProvider _provider;
  late final bool _ownsProvider;

  bool get _canManage {
    if (widget.canManageOverride != null) {
      return widget.canManageOverride!;
    }
    final role = AuthProvider.instance.currentUser?.role.toLowerCase();
    return role == 'admin' || role == 'organizer';
  }

  @override
  void initState() {
    super.initState();
    _ownsProvider = widget.notificationProvider == null;
    _provider = widget.notificationProvider ?? NotificationProvider();
    _loadNotifications();
  }

  @override
  void dispose() {
    if (_ownsProvider) {
      _provider.dispose();
    }
    super.dispose();
  }

  Future<void> _loadNotifications() {
    return _provider.loadNotifications(isManager: _canManage);
  }

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }

  Future<void> _openAddNotification() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddNotificationPage(notificationProvider: _provider),
      ),
    );
    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification sent successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _openDetail(NotificationItemModel item) async {
    if (!item.isRead) {
      await _provider.markAsRead(item.notificationId);
    }
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatDate(item.createdAt),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (_canManage) ...[
                const SizedBox(height: 4),
                Text(
                  'Read: ${item.readCount}/${item.recipientCount}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 12),
              Text(item.content),
            ],
          ),
        ),
        actions: [
          if (_canManage)
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _confirmDelete(item.notificationId);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(int notificationId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text(
          'Are you sure you want to delete this notification?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final ok = await _provider.deleteNotification(notificationId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'Notification deleted.' : 'Failed to delete notification.',
          ),
          backgroundColor: ok ? Colors.green : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _loadNotifications,
          ),
        ],
      ),
      floatingActionButton: _canManage
          ? FloatingActionButton(
              heroTag: 'add_notification_fab',
              onPressed: _openAddNotification,
              child: const Icon(Icons.add),
            )
          : null,
      body: AnimatedBuilder(
        animation: _provider,
        builder: (context, _) => _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_provider.errorMessage != null && _provider.notifications.isEmpty) {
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
                onPressed: _loadNotifications,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_provider.notifications.isEmpty) {
      return const Center(child: Text('No notifications yet.'));
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: _provider.notifications.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = _provider.notifications[index];
          final subtitleLines = _canManage
              ? '${item.content}\n${_formatDate(item.createdAt)} • Read: ${item.readCount}/${item.recipientCount}'
              : '${item.content}\n${_formatDate(item.createdAt)}';

          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: item.isRead
                    ? Colors.grey.shade200
                    : Colors.blue.shade100,
                child: Icon(
                  item.isRead
                      ? Icons.notifications_none
                      : Icons.notifications_active,
                  color: item.isRead ? Colors.grey : Colors.blue,
                ),
              ),
              title: Text(
                item.title,
                style: TextStyle(
                  fontWeight: item.isRead ? FontWeight.normal : FontWeight.bold,
                ),
              ),
              subtitle: Text(
                subtitleLines,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: true,
              trailing: item.isRead
                  ? null
                  : const Icon(Icons.circle, size: 10, color: Colors.blue),
              onTap: () => _openDetail(item),
            ),
          );
        },
      ),
    );
  }
}
