import 'package:flutter/material.dart';

import '../../../business/providers/activity_provider.dart';
import '../../../business/providers/auth_provider.dart';
import '../../../data/models/activity.dart';
import '../../../data/models/student.dart';
import '../../../data/repositories/student_repository.dart';
import 'add_activity_page.dart';
import 'student_search_register_page.dart';

class ActivityDetailPage extends StatefulWidget {
  final ActivityModel activity;
  final ActivityProvider activityProvider;

  const ActivityDetailPage({
    super.key,
    required this.activity,
    required this.activityProvider,
  });

  @override
  State<ActivityDetailPage> createState() => _ActivityDetailPageState();
}

class _ActivityDetailPageState extends State<ActivityDetailPage> {
  final _studentRepo = StudentRepository();

  late ActivityModel _activity;
  List<StudentModel> _students = [];
  int? _selectedStudentId;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
    _loadData();
  }

  @override
  void dispose() {
    _studentRepo.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await widget.activityProvider.loadRegistrations(
      activityId: _activity.activityId,
    );

    if (!AuthProvider.instance.isAdmin) return;

    try {
      final list = await _studentRepo.getStudents();
      if (!mounted) return;
      setState(() {
        _students = list;
        if (list.isNotEmpty) {
          _selectedStudentId ??= list.first.studentId;
        }
      });
    } catch (_) {
      // Không chặn giao diện nếu không tải được danh sách sinh viên
    }
  }

  Future<void> _editActivity() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddActivityPage(
          activityProvider: widget.activityProvider,
          activity: _activity,
        ),
      ),
    );
    if (updated == true && mounted) {
      final refreshed = widget.activityProvider.activities.firstWhere(
        (a) => a.activityId == _activity.activityId,
        orElse: () => _activity,
      );
      setState(() => _activity = refreshed);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cập nhật hoạt động thành công!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _deleteActivity() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text(
          'Bạn có chắc chắn muốn xóa vĩnh viễn hoạt động "${_activity.activityName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await widget.activityProvider.deleteActivity(
      _activity.activityId,
    );
    if (!mounted) return;

    if (ok) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.activityProvider.errorMessage ?? 'Không thể xóa hoạt động.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _openStudentSearch() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => StudentSearchRegisterPage(
          activity: _activity,
          activityProvider: widget.activityProvider,
        ),
      ),
    );
    if (mounted) {
      await widget.activityProvider.loadRegistrations(
        activityId: _activity.activityId,
      );
    }
  }

  Future<void> _registerForAdmin() async {
    if (_selectedStudentId == null) return;

    setState(() => _isSubmitting = true);
    final ok = await widget.activityProvider.registerStudent(
      studentId: _selectedStudentId!,
      activityId: _activity.activityId,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đăng ký tham gia thành công!'
              : widget.activityProvider.errorMessage ?? 'Đăng ký thất bại.',
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  Future<void> _registerForStudent() async {
    setState(() => _isSubmitting = true);
    final ok = await widget.activityProvider.registerCurrentStudent(
      activityId: _activity.activityId,
      userId: AuthProvider.instance.currentUser?.userId,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (ok) {
      await widget.activityProvider.loadRegistrations(
        activityId: _activity.activityId,
      );
    }
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đăng ký tham gia hoạt động thành công!'
              : widget.activityProvider.errorMessage ?? 'Đăng ký thất bại.',
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  Future<void> _updateStatus(int registrationId, String status) async {
    if (!AuthProvider.instance.isAdmin) return;

    final ok = await widget.activityProvider.updateRegistrationStatus(
      registrationId,
      status,
      activityId: _activity.activityId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đã cập nhật trạng thái: $status'
              : widget.activityProvider.errorMessage ?? 'Lỗi cập nhật.',
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} '
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final act = _activity;

    return AnimatedBuilder(
      animation: AuthProvider.instance,
      builder: (context, _) {
        final isAdmin = AuthProvider.instance.isAdmin;

        return Scaffold(
          appBar: AppBar(
            title: Text(act.activityName),
            actions: isAdmin
                ? [
                    IconButton(
                      tooltip: 'Sửa hoạt động',
                      icon: const Icon(Icons.edit),
                      onPressed: _editActivity,
                    ),
                    IconButton(
                      tooltip: 'Xóa hoạt động',
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: _deleteActivity,
                    ),
                  ]
                : null,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  act.activityName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                if (act.description != null) ...[
                  Text(act.description!),
                  const SizedBox(height: 12),
                ],
                Table(
                  border: TableBorder.all(color: Colors.grey.shade300),
                  columnWidths: const {
                    0: FlexColumnWidth(2),
                    1: FlexColumnWidth(3),
                  },
                  children: [
                    _row('Danh mục', act.categoryName ?? '#${act.categoryId}'),
                    _row('Địa điểm', act.location ?? 'Chưa cập nhật'),
                    _row('Bắt đầu', _fmt(act.startTime)),
                    _row('Kết thúc', _fmt(act.endTime)),
                    _row('Hạn đăng ký', _fmt(act.registrationDeadline)),
                    _row(
                      'Số lượng',
                      '${act.currentParticipants}/${act.maxParticipants}',
                    ),
                    _row('Trạng thái', act.status),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                Text(
                  'Đăng ký tham gia',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (isAdmin) ...[
                  _buildAdminRegisterSection(),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _openStudentSearch,
                      icon: const Icon(Icons.person_search),
                      label: const Text('Tìm & đăng ký sinh viên tham gia'),
                    ),
                  ),
                ] else
                  _buildStudentRegisterSection(),
                const SizedBox(height: 20),
                Text(
                  'Danh sách đăng ký',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                AnimatedBuilder(
                  animation: widget.activityProvider,
                  builder: (context, _) {
                    final regs = widget.activityProvider.registrations;
                    if (regs.isEmpty) {
                      return const Text('Chưa có sinh viên nào đăng ký.');
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: regs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final r = regs[index];
                        return Card(
                          child: ListTile(
                            title: Text(
                              '${r.studentCode ?? ''} ${r.studentName ?? 'SV #${r.studentId}'}',
                            ),
                            subtitle: Text('Trạng thái: ${r.status}'),
                            trailing: isAdmin
                                ? PopupMenuButton<String>(
                                    onSelected: (status) =>
                                        _updateStatus(r.registrationId, status),
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'Approved',
                                        child: Text('Duyệt (Approved)'),
                                      ),
                                      PopupMenuItem(
                                        value: 'Rejected',
                                        child: Text('Từ chối (Rejected)'),
                                      ),
                                      PopupMenuItem(
                                        value: 'Attended',
                                        child: Text('Điểm danh (Attended)'),
                                      ),
                                      PopupMenuItem(
                                        value: 'Cancelled',
                                        child: Text('Hủy (Cancelled)'),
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
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAdminRegisterSection() {
    if (_students.isEmpty) {
      return const Text('Chưa có sinh viên để đăng ký.');
    }
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            value: _selectedStudentId,
            decoration: const InputDecoration(
              labelText: 'Chọn sinh viên',
              border: OutlineInputBorder(),
            ),
            items: _students
                .map(
                  (s) => DropdownMenuItem(
                    value: s.studentId,
                    child: Text('${s.studentCode} - ${s.fullName}'),
                  ),
                )
                .toList(),
            onChanged: (val) => setState(() => _selectedStudentId = val),
          ),
        ),
        const SizedBox(width: 12),
        ElevatedButton.icon(
          onPressed: _isSubmitting ? null : () => _registerForAdmin(),
          icon: const Icon(Icons.how_to_reg),
          label: Text(_isSubmitting ? '...' : 'Đăng ký'),
        ),
      ],
    );
  }

  Widget _buildStudentRegisterSection() {
    final currentUser = AuthProvider.instance.currentUser;

    return AnimatedBuilder(
      animation: widget.activityProvider,
      builder: (context, _) {
        final alreadyRegistered = currentUser != null &&
            widget.activityProvider.registrations.any(
              (r) =>
                  r.status.toLowerCase() != 'cancelled' &&
                  r.status.toLowerCase() != 'rejected' &&
                  ((r.studentName != null &&
                          r.studentName!.trim().toLowerCase() ==
                              currentUser.fullName.trim().toLowerCase()) ||
                      (r.studentCode != null &&
                          r.studentCode!.trim().toLowerCase() ==
                              currentUser.username.trim().toLowerCase())),
            );

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentUser?.fullName ?? 'Sinh viên',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const Text('Đăng ký tham gia hoạt động này'),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: (_isSubmitting || alreadyRegistered)
                      ? null
                      : _registerForStudent,
                  icon: Icon(
                    alreadyRegistered ? Icons.check : Icons.how_to_reg,
                  ),
                  label: Text(
                    alreadyRegistered
                        ? 'Đã đăng ký'
                        : (_isSubmitting ? '...' : 'Đăng ký tham gia'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  TableRow _row(String label, String value) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(value),
        ),
      ],
    );
  }
}