import 'package:flutter/material.dart';

import '../../../business/providers/activity_provider.dart';
import '../../../data/models/activity.dart';
import '../../../data/models/registration.dart';
import '../../widgets/activity_image_view.dart';
import 'add_activity_page.dart';
import 'payment_qr_page.dart';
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
  late ActivityModel _activity;
  final PageController _pageController = PageController();
  int _currentImageIndex = 0;

  @override
  void initState() {
    super.initState();
    _activity = widget.activity;
    widget.activityProvider.loadRegistrations(activityId: _activity.activityId);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToImage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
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
  }

  Future<void> _registerCurrentUser() async {
    final ok = await widget.activityProvider.registerCurrentStudent(
      activityId: _activity.activityId,
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.activityProvider.errorMessage ?? 'Registration failed.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final regs = widget.activityProvider.registrations;
    if (_activity.isCharged == true && regs.isNotEmpty) {
      await _openPaymentQr(regs.first);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đăng ký tham gia thành công!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _openPaymentQr(RegistrationModel registration) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentQrPage(
          registration: registration,
          activityProvider: widget.activityProvider,
        ),
      ),
    );
  }

  Future<void> _updateStatus(int registrationId, String status) async {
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

    return Scaffold(
      appBar: AppBar(
        title: Text(act.activityName),
        actions: [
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
        ],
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
            if (act.images.isNotEmpty) ...[
              SizedBox(
                height: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: act.images.length,
                        onPageChanged: (index) {
                          setState(() => _currentImageIndex = index);
                        },
                        itemBuilder: (context, index) {
                          return Container(
                            color: Colors.grey.shade100,
                            alignment: Alignment.center,
                            child: ActivityImageView(
                              path: act.images[index],
                              width: double.infinity,
                              height: 220,
                              fit: BoxFit.contain,
                            ),
                          );
                        },
                      ),
                    ),
                    if (act.images.length > 1) ...[
                      Positioned(
                        left: 8,
                        child: IconButton.filled(
                          tooltip: 'Ảnh trước',
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _currentImageIndex > 0
                              ? () => _goToImage(_currentImageIndex - 1)
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                      ),
                      Positioned(
                        right: 8,
                        child: IconButton.filled(
                          tooltip: 'Ảnh tiếp theo',
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _currentImageIndex < act.images.length - 1
                              ? () => _goToImage(_currentImageIndex + 1)
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_currentImageIndex + 1} / ${act.images.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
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
                _row(
                  'Chi phí',
                  act.isCharged == null
                      ? 'Chưa cập nhật'
                      : (act.isCharged! ? 'Tính phí' : 'Miễn phí'),
                ),
                _row('Trạng thái', act.status),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _registerCurrentUser,
                icon: Icon(
                  act.isCharged == true ? Icons.qr_code_2 : Icons.how_to_reg,
                ),
                label: Text(
                  act.isCharged == true
                      ? 'Đăng ký & Thanh toán QR'
                      : 'Đăng ký tham gia',
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _openStudentSearch,
                icon: const Icon(Icons.person_search),
                label: const Text('Tìm & đăng ký sinh viên tham gia'),
              ),
            ),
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
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (act.isCharged == true && r.status == 'Pending')
                              IconButton(
                                tooltip: 'Pay via QR',
                                icon: const Icon(
                                  Icons.qr_code_2,
                                  color: Colors.blue,
                                ),
                                onPressed: () => _openPaymentQr(r),
                              ),
                            PopupMenuButton<String>(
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
                            ),
                          ],
                        ),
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
