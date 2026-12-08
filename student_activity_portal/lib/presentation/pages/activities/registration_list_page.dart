import 'package:flutter/material.dart';

import '../../../business/providers/activity_provider.dart';
import '../../../business/providers/auth_provider.dart';

class RegistrationListPage extends StatefulWidget {
  final ActivityProvider activityProvider;

  const RegistrationListPage({super.key, required this.activityProvider});

  @override
  State<RegistrationListPage> createState() => _RegistrationListPageState();
}

class _RegistrationListPageState extends State<RegistrationListPage> {
  @override
  void initState() {
    super.initState();
    widget.activityProvider.loadRegistrations();
  }

  Future<void> _updateStatus(int id, String status) async {
    if (!AuthProvider.instance.isAdmin) return;

    final ok = await widget.activityProvider.updateRegistrationStatus(
      id,
      status,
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

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AuthProvider.instance,
      builder: (context, _) {
        final isAdmin = AuthProvider.instance.isAdmin;

        return Scaffold(
          appBar: AppBar(
            title: Text(isAdmin ? 'Quản lý đăng ký' : 'Đăng ký của tôi'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => widget.activityProvider.loadRegistrations(),
              ),
            ],
          ),
          body: AnimatedBuilder(
            animation: widget.activityProvider,
            builder: (context, _) {
              final regs = widget.activityProvider.registrations;
              if (regs.isEmpty) {
                return const Center(child: Text('Chưa có lượt đăng ký nào.'));
              }
              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: regs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = regs[index];
                  return Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.assignment_ind,
                        color: Colors.blue,
                      ),
                      title: Text(
                        item.activityName ?? 'Hoạt động #${item.activityId}',
                      ),
                      subtitle: Text(
                        '${item.studentCode ?? ''} ${item.studentName ?? 'SV #${item.studentId}'}\n'
                        'Trạng thái: ${item.status}',
                      ),
                      isThreeLine: true,
                      trailing: isAdmin
                          ? PopupMenuButton<String>(
                              onSelected: (s) =>
                                  _updateStatus(item.registrationId, s),
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'Approved',
                                  child: Text('Duyệt'),
                                ),
                                PopupMenuItem(
                                  value: 'Rejected',
                                  child: Text('Từ chối'),
                                ),
                                PopupMenuItem(
                                  value: 'Attended',
                                  child: Text('Đã tham gia'),
                                ),
                                PopupMenuItem(
                                  value: 'Cancelled',
                                  child: Text('Hủy'),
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