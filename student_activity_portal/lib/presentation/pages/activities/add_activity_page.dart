import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../business/providers/activity_provider.dart';
import '../../../data/models/activity.dart';
import '../../widgets/activity_image_view.dart';

class AddActivityPage extends StatefulWidget {
  final ActivityProvider activityProvider;
  final ActivityModel? activity;
  final Future<List<String>> Function()? onPickImages;

  const AddActivityPage({
    super.key,
    required this.activityProvider,
    this.activity,
    this.onPickImages,
  });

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
  String _status = 'Published';
  bool? _isCharged;
  List<String> _images = [];
  final Set<String> _newlyUploadedImages = {};
  DateTime _startTime = DateTime.now().add(const Duration(days: 3));
  DateTime _endTime = DateTime.now().add(const Duration(days: 3, hours: 3));
  DateTime _deadline = DateTime.now().add(const Duration(days: 2));
  bool _isSaving = false;
  bool _isUploadingImages = false;

  bool get _isEditing => widget.activity != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.activity;
    if (existing != null) {
      _categoryId = existing.categoryId;
      _nameCtrl.text = existing.activityName;
      _descCtrl.text = existing.description ?? '';
      _isCharged = existing.isCharged;
      _images = List<String>.from(
        existing.images.isNotEmpty
            ? existing.images
            : (existing.image != null && existing.image!.trim().isNotEmpty
                ? [existing.image!]
                : const <String>[]),
      );
      _locationCtrl.text = existing.location ?? '';
      _maxCtrl.text = '${existing.maxParticipants}';
      _startTime = existing.startTime;
      _endTime = existing.endTime;
      _deadline = existing.registrationDeadline;
      _status = existing.status;
    } else {
      final cats = widget.activityProvider.categories;
      if (cats.isNotEmpty) {
        _categoryId = cats.first.categoryId;
      }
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

  Future<void> _pickAndUploadImages() async {
    setState(() => _isUploadingImages = true);
    try {
      List<String> uploadedPaths;
      if (widget.onPickImages != null) {
        uploadedPaths = await widget.onPickImages!();
      } else {
        final pickedFiles = await FilePicker.pickFiles(
          type: FileType.image,
        );
        if (pickedFiles.isEmpty) {
          return;
        }
        final files = <({String name, String? path, List<int>? bytes})>[];
        for (final f in pickedFiles) {
          final bytes = f.path == null ? await f.readAsBytes() : null;
          files.add((name: f.name, path: f.path, bytes: bytes));
        }
        uploadedPaths = await widget.activityProvider.uploadImages(files);
      }

      if (!mounted) return;
      if (uploadedPaths.isEmpty && widget.activityProvider.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.activityProvider.errorMessage!),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        for (final path in uploadedPaths) {
          if (!_images.contains(path)) {
            _images.add(path);
            _newlyUploadedImages.add(path);
          }
        }
      });
    } finally {
      if (mounted) setState(() => _isUploadingImages = false);
    }
  }

  void _removeImage(int index) {
    final removed = _images[index];
    setState(() {
      _images.removeAt(index);
    });
    if (_newlyUploadedImages.remove(removed)) {
      widget.activityProvider.deleteUploadedImage(removed);
    }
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

    final desc = _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim();
    final loc = _locationCtrl.text.trim().isEmpty
        ? null
        : _locationCtrl.text.trim();
    final max = int.tryParse(_maxCtrl.text.trim()) ?? 50;

    final ok = _isEditing
        ? await widget.activityProvider.updateActivity(
            activityId: widget.activity!.activityId,
            categoryId: _categoryId!,
            activityName: _nameCtrl.text.trim(),
            description: desc,
            images: _images,
            isCharged: _isCharged,
            location: loc,
            startTime: _startTime,
            endTime: _endTime,
            registrationDeadline: _deadline,
            maxParticipants: max,
            status: _status,
          )
        : await widget.activityProvider.createActivity(
            categoryId: _categoryId!,
            activityName: _nameCtrl.text.trim(),
            description: desc,
            images: _images,
            isCharged: _isCharged,
            location: loc,
            startTime: _startTime,
            endTime: _endTime,
            registrationDeadline: _deadline,
            maxParticipants: max,
          );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.activityProvider.errorMessage ?? 'Could not save activity.',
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
      appBar: AppBar(
        title: Text(_isEditing ? 'Update Activity' : 'Add New Activity'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              DropdownButtonFormField<int>(
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Category'),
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
                    val == null ? 'Please select a category' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Activity Name'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter activity name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationCtrl,
                decoration: const InputDecoration(labelText: 'Location'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _maxCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Max Participants'),
              ),
              const SizedBox(height: 12),
              if (_isEditing) ...[
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'Draft', child: Text('Draft')),
                    DropdownMenuItem(
                      value: 'Published',
                      child: Text('Published'),
                    ),
                    DropdownMenuItem(value: 'Ongoing', child: Text('Ongoing')),
                    DropdownMenuItem(
                      value: 'Completed',
                      child: Text('Completed'),
                    ),
                    DropdownMenuItem(
                      value: 'Cancelled',
                      child: Text('Cancelled'),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _status = val);
                  },
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              const Text(
                'Participation Fee (optional)',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Free'),
                    selected: _isCharged == false,
                    onSelected: (selected) {
                      setState(() => _isCharged = selected ? false : null);
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Paid'),
                    selected: _isCharged == true,
                    onSelected: (selected) {
                      setState(() => _isCharged = selected ? true : null);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Images (optional)',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  ElevatedButton.icon(
                    onPressed: _isUploadingImages ? null : _pickAndUploadImages,
                    icon: _isUploadingImages
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_photo_alternate),
                    label: Text(
                      _isUploadingImages ? 'Uploading...' : 'Add Image',
                    ),
                  ),
                ],
              ),
              if (_images.isNotEmpty) ...[
                const SizedBox(height: 8),
                ...List.generate(_images.length, (index) {
                  final path = _images[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: ActivityImageView(
                          path: path,
                          width: 48,
                          height: 48,
                        ),
                      ),
                      title: Text(
                        path.split(RegExp(r'[/\\]')).last,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        tooltip: 'Delete Image',
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _removeImage(index),
                      ),
                    ),
                  );
                }),
              ],
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Start Date: ${_fmtDate(_startTime)}'),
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
                title: Text('Registration Deadline: ${_fmtDate(_deadline)}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _pickDate(_deadline, (d) {
                  setState(() => _deadline = d);
                }),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isSaving ? null : _submit,
                child: Text(
                  _isSaving
                      ? 'Saving...'
                      : (_isEditing ? 'Save Changes' : 'Create Activity'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
