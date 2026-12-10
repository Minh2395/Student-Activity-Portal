import 'package:flutter/foundation.dart';

import '../../data/models/activity.dart';
import '../../data/models/activity_category.dart';
import '../../data/models/payment_receipt.dart';
import '../../data/models/registration.dart';
import '../../data/repositories/activity_category_repository.dart';
import '../../data/repositories/activity_repository.dart';
import '../../data/repositories/registration_repository.dart';

class ActivityProvider extends ChangeNotifier {
  final ActivityCategoryRepository _categoryRepo;
  final ActivityRepository _activityRepo;
  final RegistrationRepository _registrationRepo;

  ActivityProvider({
    ActivityCategoryRepository? categoryRepo,
    ActivityRepository? activityRepo,
    RegistrationRepository? registrationRepo,
  }) : _categoryRepo = categoryRepo ?? ActivityCategoryRepository(),
       _activityRepo = activityRepo ?? ActivityRepository(),
       _registrationRepo = registrationRepo ?? RegistrationRepository();

  List<ActivityCategoryModel> _categories = [];
  List<ActivityModel> _activities = [];
  List<RegistrationModel> _registrations = [];
  int? _selectedCategoryId;
  bool _isLoading = false;
  String? _errorMessage;

  List<ActivityCategoryModel> get categories => _categories;
  List<ActivityModel> get activities => _activities;
  List<RegistrationModel> get registrations => _registrations;
  int? get selectedCategoryId => _selectedCategoryId;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadInitial() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _categories = await _categoryRepo.getCategories();
      _activities = await _activityRepo.getActivities(
        categoryId: _selectedCategoryId,
      );
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectCategory(int? categoryId) async {
    _selectedCategoryId = categoryId;
    await loadActivities();
  }

  Future<void> loadCategories() async {
    try {
      _categories = await _categoryRepo.getCategories();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> loadActivities() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _activities = await _activityRepo.getActivities(
        categoryId: _selectedCategoryId,
      );
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createCategory(String name, String? description) async {
    _errorMessage = null;
    try {
      final created = await _categoryRepo.createCategory(
        categoryName: name,
        description: description,
      );
      _categories.add(created);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateCategory(int id, String name, String? description) async {
    _errorMessage = null;
    try {
      final updated = await _categoryRepo.updateCategory(
        categoryId: id,
        categoryName: name,
        description: description,
      );
      final idx = _categories.indexWhere((c) => c.categoryId == id);
      if (idx != -1) _categories[idx] = updated;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCategory(int id) async {
    _errorMessage = null;
    try {
      await _categoryRepo.deleteCategory(id);
      _categories.removeWhere((c) => c.categoryId == id);
      if (_selectedCategoryId == id) _selectedCategoryId = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<List<String>> uploadImages(
    List<({String name, String? path, List<int>? bytes})> files,
  ) async {
    _errorMessage = null;
    try {
      return await _activityRepo.uploadImages(files);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return const [];
    }
  }

  Future<void> deleteUploadedImage(String path) async {
    try {
      await _activityRepo.deleteUploadedImage(path);
    } catch (_) {
      // Ignore cleanup failure for unsaved image
    }
  }

  Future<bool> createActivity({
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
  }) async {
    _errorMessage = null;
    try {
      final created = await _activityRepo.createActivity(
        categoryId: categoryId,
        activityName: activityName,
        description: description,
        images: images,
        isCharged: isCharged,
        location: location,
        startTime: startTime,
        endTime: endTime,
        registrationDeadline: registrationDeadline,
        maxParticipants: maxParticipants,
      );
      _activities.insert(0, created);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateActivity({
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
    _errorMessage = null;
    try {
      final updated = await _activityRepo.updateActivity(
        activityId: activityId,
        categoryId: categoryId,
        activityName: activityName,
        description: description,
        images: images,
        isCharged: isCharged,
        location: location,
        startTime: startTime,
        endTime: endTime,
        registrationDeadline: registrationDeadline,
        maxParticipants: maxParticipants,
        status: status,
      );
      final idx = _activities.indexWhere((a) => a.activityId == activityId);
      if (idx != -1) _activities[idx] = updated;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteActivity(int activityId) async {
    _errorMessage = null;
    try {
      await _activityRepo.deleteActivity(activityId);
      _activities.removeWhere((a) => a.activityId == activityId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<ActivityModel?> getActivityById(int id) async {
    for (final act in _activities) {
      if (act.activityId == id) return act;
    }
    try {
      return await _activityRepo.getActivityById(id);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  Future<void> loadRegistrations({int? activityId, int? studentId}) async {
    _errorMessage = null;
    try {
      _registrations = await _registrationRepo.getRegistrations(
        activityId: activityId,
        studentId: studentId,
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> registerStudent({
    required int studentId,
    required int activityId,
  }) async {
    _errorMessage = null;
    try {
      final created = await _registrationRepo.register(
        studentId: studentId,
        activityId: activityId,
      );
      _registrations.insert(0, created);
      await loadActivities();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> registerCurrentStudent({
    required int activityId,
    int? userId,
  }) async {
    _errorMessage = null;
    try {
      final created = await _registrationRepo.registerForCurrentUser(
        activityId: activityId,
        userId: userId,
      );
      _registrations.insert(0, created);
      await loadActivities();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<PaymentReceiptModel?> simulatePayment(int registrationId) async {
    _errorMessage = null;
    try {
      final receipt = await _registrationRepo.simulatePayment(registrationId);
      final idx = _registrations.indexWhere(
        (r) => r.registrationId == registrationId,
      );
      if (idx != -1) {
        final current = _registrations[idx];
        _registrations[idx] = RegistrationModel(
          registrationId: current.registrationId,
          studentId: current.studentId,
          studentCode: current.studentCode,
          studentName: current.studentName,
          activityId: current.activityId,
          activityName: current.activityName,
          registeredAt: current.registeredAt,
          status: receipt.status,
          isPayed: receipt.isPayed,
          isCharged: current.isCharged,
        );
      }
      await loadActivities();
      return receipt;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  Future<bool> deleteRegistration(int registrationId) async {
    _errorMessage = null;
    try {
      await _registrationRepo.deleteRegistration(registrationId);
      _registrations.removeWhere((r) => r.registrationId == registrationId);
      await loadActivities();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateRegistrationStatus(
    int registrationId,
    String status, {
    int? activityId,
  }) async {
    _errorMessage = null;
    try {
      final updated = await _registrationRepo.updateStatus(
        registrationId: registrationId,
        status: status,
      );
      final idx = _registrations.indexWhere(
        (r) => r.registrationId == registrationId,
      );
      if (idx != -1) _registrations[idx] = updated;
      await loadActivities();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _categoryRepo.dispose();
    _activityRepo.dispose();
    _registrationRepo.dispose();
    super.dispose();
  }
}