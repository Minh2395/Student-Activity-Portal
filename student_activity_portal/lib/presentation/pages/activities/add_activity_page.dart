import 'package:flutter/material.dart';

import '../../../business/providers/activity_provider.dart';

class AddActivityPage extends StatefulWidget {
  final ActivityProvider activityProvider;

  const AddActivityPage({super.key, required this.activityProvider});

  @override
  State<AddActivityPage> createState() => _AddActivityPageState();
}

class _AddActivityPageState extends State<AddActivityPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _maxCtrl = TextEditingController(text: '100');

  int? _categoryId;
  DateTime _startTime = DateTime.now().add(const Duration(days: 3));
  DateTime _endTime = DateTime.now().add(const Duration(days: 3, hours: 3));
  DateTime _deadline = DateTime.now().add(const Duration(days: 2));
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final cats = widget.activityProvider.categories;
    if (cats.isNotEmpty) {
      _categoryId = cats.first.categoryId;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(
    DateTime current,
    ValueChanged<DateTime> onPicked,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      onPicked(
        DateTime(picked.year, picked.month, picked.day, current.hour, 0),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _categoryId == null) return;
    setState(() => _isSaving = true);

    final ok = await widget.activityProvider.createActivity(
      categoryId: _categoryId!,
      activityName: _nameCtrl.text.trim(),
      description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      location:
          _locationCtrl.text.trim().isEmpty ? null : _locationCtrl.text.trim(),
      startTime: _startTime,
      endTime: _endTime,
      registrationDeadline: _deadline,
      maxParticipants: int.tryParse(_maxCtrl.text.trim()) ?? 50,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.activityProvider.errorMessage ?? 'Không thể tạo hoạt động.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final categories = widget.activityProvider.categories;

    return Scaffold(
      appBar: AppBar(title: const Text('Thêm hoạt động mới')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              DropdownButtonFormField<int>(
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Danh mục'),
                items: categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.categoryId,
                        child: Text(c.categoryName),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _categoryId = val),
                validator: (val) =>
                    val == null ? 'Vui lòng chọn danh mục' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Tên hoạt động'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Nhập tên hoạt động' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationCtrl,
                decoration: const InputDecoration(labelText: 'Địa điểm'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _maxCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Số lượng tối đa'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(labelText: 'Mô tả'),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Ngày bắt đầu: ${_fmtDate(_startTime)}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _pickDate(_startTime, (d) {
                  setState(() {
                    _startTime = d;
                    _endTime = d.add(const Duration(hours: 3));
                  });
                }),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Hạn đăng ký: ${_fmtDate(_deadline)}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _pickDate(_deadline, (d) {
                  setState(() => _deadline = d);
                }),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isSaving ? null : _submit,
                child: Text(_isSaving ? 'Đang lưu...' : 'Tạo hoạt động'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
