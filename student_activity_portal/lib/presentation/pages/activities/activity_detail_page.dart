import 'package:flutter/material.dart';

import '../../../business/providers/activity_provider.dart';
import '../../../business/providers/auth_provider.dart';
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
          content: Text('Activity updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _deleteActivity() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: Text(
          'Are you sure you want to permanently delete "${_activity.activityName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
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
            widget.activityProvider.errorMessage ?? 'Could not delete activity.',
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
          content: Text('Registered successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _openPaymentQr(RegistrationModel registration) async {
    final paid = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentQrPage(
          registration: registration,
          activityProvider: widget.activityProvider,
        ),
      ),
    );
    if (paid == true && mounted) {
      await widget.activityProvider.loadRegistrations(
        activityId: _activity.activityId,
      );
    }
  }

  Future<void> _confirmCancelRegistration(
    RegistrationModel registration, {
    bool isAdminAction = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Cancellation'),
        content: Text(
          isAdminAction
              ? 'Are you sure you want to cancel and delete registration for "${registration.studentName ?? 'Student #${registration.studentId}'}"?'
              : 'Are you sure you want to cancel your registration for "${_activity.activityName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('No'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm Cancel'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await widget.activityProvider.deleteRegistration(
      registration.registrationId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Registration cancelled.'
              : widget.activityProvider.errorMessage ?? 'Could not cancel registration.',
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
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
              ? 'Updated status: $status'
              : widget.activityProvider.errorMessage ?? 'Update failed.',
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
                      tooltip: 'Edit Activity',
                      icon: const Icon(Icons.edit),
                      onPressed: _editActivity,
                    ),
                    IconButton(
                      tooltip: 'Delete Activity',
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
                          tooltip: 'Previous Image',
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
                          tooltip: 'Next Image',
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
                _row('Category', act.categoryName ?? '#${act.categoryId}'),
                _row('Location', act.location ?? 'Not updated'),
                _row('Start Time', _fmt(act.startTime)),
                _row('End Time', _fmt(act.endTime)),
                _row('Deadline', _fmt(act.registrationDeadline)),
                _row(
                  'Participants',
                  '${act.currentParticipants}/${act.maxParticipants}',
                ),
                _row(
                  'Fee',
                  act.isCharged == null
                      ? 'Not updated'
                      : (act.isCharged! ? 'Paid' : 'Free'),
                ),
                _row('Status', act.status),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            if (isAdmin)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _openStudentSearch,
                  icon: const Icon(Icons.person_search),
                  label: const Text('Search & Register Student'),
                ),
              )
            else
              AnimatedBuilder(
                animation: widget.activityProvider,
                builder: (context, _) {
                  final regs = widget.activityProvider.registrations
                      .where((r) => r.activityId == act.activityId)
                      .toList();
                  final myReg = regs.isNotEmpty ? regs.first : null;

                  if (myReg == null) {
                    return SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _registerCurrentUser,
                        icon: Icon(
                          act.isCharged == true
                              ? Icons.qr_code_2
                              : Icons.how_to_reg,
                        ),
                        label: Text(
                          act.isCharged == true
                              ? 'Register & Pay via QR'
                              : 'Register',
                        ),
                      ),
                    );
                  }

                  return Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                          onPressed: () => _confirmCancelRegistration(myReg),
                          icon: const Icon(Icons.cancel_outlined),
                          label: const Text('Cancel Registration'),
                        ),
                      ),
                      if (act.isCharged == true) ...[
                        const SizedBox(width: 8),
                        if (myReg.isPayed)
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.green),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                    size: 18,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Paid',
                                    style: TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _openPaymentQr(myReg),
                              icon: const Icon(Icons.qr_code_2),
                              label: const Text('Pay via QR'),
                            ),
                          ),
                      ],
                    ],
                  );
                },
              ),
            if (isAdmin) ...[
              const SizedBox(height: 20),
              Text(
                'Registrations',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              AnimatedBuilder(
                animation: widget.activityProvider,
                builder: (context, _) {
                  final regs = widget.activityProvider.registrations;
                  if (regs.isEmpty) {
                    return const Text('No students registered yet.');
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: regs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final r = regs[index];
                      final paymentText = act.isCharged == true
                          ? ' • ${r.isPayed ? 'Paid' : 'Unpaid'}'
                          : '';
                      return Card(
                        child: ListTile(
                          title: Text(
                            '${r.studentCode ?? ''} ${r.studentName ?? 'Student #${r.studentId}'}',
                          ),
                          subtitle: Text('Status: ${r.status}$paymentText'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (act.isCharged == true && !r.isPayed)
                                IconButton(
                                  tooltip: 'Pay via QR',
                                  icon: const Icon(
                                    Icons.qr_code_2,
                                    color: Colors.blue,
                                  ),
                                  onPressed: () => _openPaymentQr(r),
                                ),
                              PopupMenuButton<String>(
                                onSelected: (status) {
                                  if (status == 'Delete') {
                                    _confirmCancelRegistration(
                                      r,
                                      isAdminAction: true,
                                    );
                                  } else {
                                    _updateStatus(r.registrationId, status);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'Pending',
                                    child: Text('Pending'),
                                  ),
                                  PopupMenuItem(
                                    value: 'Approved',
                                    child: Text('Approve'),
                                  ),
                                  PopupMenuItem(
                                    value: 'Rejected',
                                    child: Text('Reject'),
                                  ),
                                  PopupMenuItem(
                                    value: 'Attended',
                                    child: Text('Attended'),
                                  ),
                                  PopupMenuItem(
                                    value: 'Delete',
                                    child: Text(
                                      'Cancel (Delete)',
                                      style: TextStyle(color: Colors.red),
                                    ),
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
