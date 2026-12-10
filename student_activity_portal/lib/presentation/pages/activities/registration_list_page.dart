import 'package:flutter/material.dart';

import '../../../business/providers/activity_provider.dart';
import '../../../business/providers/auth_provider.dart';
import '../../../data/models/registration.dart';
import 'activity_detail_page.dart';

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
              ? 'Updated status: $status'
              : widget.activityProvider.errorMessage ?? 'Update failed.',
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  Future<void> _confirmDeleteRegistration(RegistrationModel item) async {
    if (!AuthProvider.instance.isAdmin) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Cancellation'),
        content: Text(
          'Are you sure you want to cancel and delete registration for '
          '"${item.studentName ?? 'Student #${item.studentId}'}"?',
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
      item.registrationId,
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

  Future<void> _openActivityDetail(RegistrationModel item) async {
    final activity = await widget.activityProvider.getActivityById(
      item.activityId,
    );
    if (!mounted) return;
    if (activity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.activityProvider.errorMessage ??
                'Activity not found.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ActivityDetailPage(
          activity: activity,
          activityProvider: widget.activityProvider,
        ),
      ),
    );
    if (mounted) {
      await widget.activityProvider.loadRegistrations();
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
            title: Text(isAdmin ? 'Manage Registrations' : 'My Registrations'),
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
                return const Center(child: Text('No registrations found.'));
              }
              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: regs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = regs[index];
                  final paymentLabel = item.isCharged == true
                      ? ' • ${item.isPayed ? 'Paid' : 'Unpaid'}'
                      : '';
                  return Card(
                    child: ListTile(
                      onTap: () => _openActivityDetail(item),
                      leading: const Icon(
                        Icons.assignment_ind,
                        color: Colors.blue,
                      ),
                      title: Text(
                        item.activityName ?? 'Activity #${item.activityId}',
                      ),
                      subtitle: Text(
                        '${item.studentCode ?? ''} ${item.studentName ?? 'Student #${item.studentId}'}\n'
                        'Status: ${item.status}$paymentLabel',
                      ),
                      isThreeLine: true,
                      trailing: isAdmin
                          ? PopupMenuButton<String>(
                              onSelected: (s) {
                                if (s == 'Delete') {
                                  _confirmDeleteRegistration(item);
                                } else {
                                  _updateStatus(item.registrationId, s);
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
                            )
                          : const Icon(Icons.chevron_right),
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