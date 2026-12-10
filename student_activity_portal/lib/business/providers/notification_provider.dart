import 'package:flutter/foundation.dart';

import '../../data/models/notification_item.dart';
import '../../data/repositories/notification_repository.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationRepository _repository;

  NotificationProvider({NotificationRepository? repository})
    : _repository = repository ?? NotificationRepository();

  List<NotificationItemModel> _notifications = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<NotificationItemModel> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> loadNotifications({bool isManager = false, int? userId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _notifications = isManager
          ? await _repository.getNotifications(userId: userId)
          : await _repository.getMyNotifications();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createNotification({
    required String title,
    required String content,
    List<int>? userIds,
  }) async {
    _errorMessage = null;
    try {
      final created = await _repository.createNotification(
        title: title,
        content: content,
        userIds: userIds,
      );
      _notifications.insert(0, created);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> markAsRead(int notificationId) async {
    _errorMessage = null;
    try {
      final updated = await _repository.markAsRead(notificationId);
      final idx = _notifications.indexWhere(
        (n) => n.notificationId == notificationId,
      );
      if (idx != -1) {
        _notifications[idx] = updated;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteNotification(int notificationId) async {
    _errorMessage = null;
    try {
      await _repository.deleteNotification(notificationId);
      _notifications.removeWhere((n) => n.notificationId == notificationId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _repository.dispose();
    super.dispose();
  }
}
