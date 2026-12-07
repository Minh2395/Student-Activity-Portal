import 'package:flutter/material.dart';

import '../../../business/providers/activity_provider.dart';
import '../../../data/models/activity.dart';
import '../../../data/models/student.dart';
import '../../../data/repositories/student_repository.dart';

class StudentSearchRegisterPage extends StatefulWidget {
  final ActivityModel activity;
  final ActivityProvider activityProvider;

  const StudentSearchRegisterPage({
    super.key,
    required this.activity,
    required this.activityProvider,
  });

  @override
  State<StudentSearchRegisterPage> createState() =>
      _StudentSearchRegisterPageState();
}

class _StudentSearchRegisterPageState extends State<StudentSearchRegisterPage> {
  final _studentRepo = StudentRepository();
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _classQuery = '';

  List<StudentModel> _allStudents = [];
  List<StudentModel> _results = [];
  bool _isLoading = true;
  bool _hasSearched = false;
  bool _isRegistering = false;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _phoneCtrl.dispose();
    _studentRepo.dispose();
    super.dispose();
  }

  Future<void> _loadStudents() async {
    try {
      final list = await _studentRepo.getStudents();
      if (!mounted) return;
      setState(() {
        _allStudents = list;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  List<String> get _classOptions {
    return _allStudents
        .map((s) => s.className?.trim() ?? '')
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
  }

  void _search() {
    final nameQ = _nameCtrl.text.trim().toLowerCase();
    final codeQ = _codeCtrl.text.trim().toLowerCase();
    final phoneQ = _phoneCtrl.text.trim().toLowerCase();
    final classQ = _classQuery.trim().toLowerCase();

    final filtered = _allStudents.where((s) {
      if (nameQ.isNotEmpty && !s.fullName.toLowerCase().contains(nameQ)) {
        return false;
      }
      if (codeQ.isNotEmpty && !s.studentCode.toLowerCase().contains(codeQ)) {
        return false;
      }
      if (phoneQ.isNotEmpty &&
          !(s.phoneNumber ?? '').toLowerCase().contains(phoneQ)) {
        return false;
      }
      if (classQ.isNotEmpty &&
          !(s.className ?? '').toLowerCase().contains(classQ)) {
        return false;
      }
      return true;
    }).toList();

    setState(() {
      _hasSearched = true;
      _results = filtered;
    });
  }

  Future<void> _registerStudent(StudentModel student) async {
    setState(() => _isRegistering = true);
    final ok = await widget.activityProvider.registerStudent(
      studentId: student.studentId,
      activityId: widget.activity.activityId,
    );
    if (!mounted) return;
    setState(() => _isRegistering = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đã đăng ký cho ${student.fullName}!'
              : widget.activityProvider.errorMessage ?? 'Đăng ký thất bại.',
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
    if (ok) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tìm sinh viên đăng ký')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tên sinh viên',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _codeCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Mã số sinh viên',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Số điện thoại',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Autocomplete<String>(
                    optionsBuilder: (textEditingValue) {
                      final q = textEditingValue.text.trim().toLowerCase();
                      if (q.isEmpty) return _classOptions;
                      return _classOptions.where(
                        (c) => c.toLowerCase().contains(q),
                      );
                    },
                    onSelected: (selection) => _classQuery = selection,
                    fieldViewBuilder:
                        (context, textCtrl, focusNode, onSubmitted) {
                          return TextField(
                            controller: textCtrl,
                            focusNode: focusNode,
                            onChanged: (val) => _classQuery = val,
                            decoration: const InputDecoration(
                              labelText: 'Lớp',
                              border: OutlineInputBorder(),
                            ),
                          );
                        },
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _search,
                      icon: const Icon(Icons.search),
                      label: const Text('Tìm sinh viên'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: !_hasSearched
                        ? const Center(
                            child: Text('Nhập thông tin và nhấn Tìm sinh viên.'),
                          )
                        : _results.isEmpty
                        ? const Center(
                            child: Text('Không tìm thấy sinh viên phù hợp.'),
                          )
                        : ListView.separated(
                            itemCount: _results.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final s = _results[index];
                              return Card(
                                child: ListTile(
                                  title: Text(
                                    '${s.studentCode} - ${s.fullName}',
                                  ),
                                  subtitle: Text(
                                    'Lớp: ${s.className ?? 'Chưa có'} • SĐT: ${s.phoneNumber ?? 'Chưa có'}',
                                  ),
                                  trailing: ElevatedButton(
                                    onPressed: _isRegistering
                                        ? null
                                        : () => _registerStudent(s),
                                    child: const Text('Đăng ký'),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}
