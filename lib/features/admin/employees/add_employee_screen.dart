// lib/features/admin/employees/add_employee_screen.dart

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/services/api_service.dart';

class AddEmployeeScreen extends StatefulWidget {
  const AddEmployeeScreen({super.key});

  @override
  State<AddEmployeeScreen> createState() => _AddEmployeeScreenState();
}

class _AddEmployeeScreenState extends State<AddEmployeeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _api = ApiService();

  final _idCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _leaveCtrl = TextEditingController(text: '12');

  Uint8List? _imageBytes;
  String _imageName = 'photo.jpg';

  bool _submitting = false;
  String? _successMsg;
  String? _errorMsg;

  String? _selectedDepartment;

  final List<String> _departments = [
    'IT', 'HR', 'Finance', 'Marketing', 'Sales',
    'Admin', 'Operations', 'Testing', 'Support', 'Management',
  ];

  @override
  void dispose() {
    _idCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _leaveCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 800,
    );

    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _imageName = picked.name.isNotEmpty ? picked.name : 'photo.jpg';
        _errorMsg = null;
      });
    }
  }

  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textMuted,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Select Photo',
              style: GoogleFonts.syne(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _PickOption(
                    icon: Icons.camera_alt_outlined,
                    label: 'Camera',
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.camera);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _PickOption(
                    icon: Icons.photo_library_outlined,
                    label: 'Gallery',
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.gallery);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_imageBytes == null) {
      setState(() => _errorMsg = 'Please select a face photo');
      return;
    }

    if (_selectedDepartment == null) {
      setState(() => _errorMsg = 'Please select a department');
      return;
    }

    setState(() {
      _submitting = true;
      _errorMsg = null;
      _successMsg = null;
    });

    try {
      final result = await _api.addEmployee(
        employeeId: _idCtrl.text.trim(),
        name: _nameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        department: _selectedDepartment!,
        phone: _phoneCtrl.text.trim(),
        leaveRemaining: int.parse(_leaveCtrl.text.trim()),
        imageBytes: _imageBytes!,
        fileName: _imageName,
      );

      if (result['success'] == true) {
        setState(() {
          _successMsg = 'Employee ${_nameCtrl.text} added successfully!';
          _submitting = false;
        });
        _clearForm();
      } else {
        setState(() {
          _errorMsg = result['message'] ?? 'Failed to add employee';
          _submitting = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMsg = 'Connection error. Check backend server.';
        _submitting = false;
      });
    }
  }

  void _clearForm() {
    _idCtrl.clear();
    _nameCtrl.clear();
    _emailCtrl.clear();
    _phoneCtrl.clear();
    _leaveCtrl.text = '12';

    setState(() {
      _imageBytes = null;
      _selectedDepartment = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Add New Employee',
              subtitle: 'Fill details and upload face photo',
            ),

            const SizedBox(height: 28),

            _buildPhotoSection(),

            const SizedBox(height: 28),

            GlassCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'Employee ID',
                          controller: _idCtrl,
                          validator: (v) =>
                              v!.isEmpty ? 'Required' : null,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: AppTextField(
                          label: 'Full Name',
                          controller: _nameCtrl,
                          validator: (v) =>
                              v!.isEmpty ? 'Required' : null,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  AppTextField(
                    label: 'Email',
                    controller: _emailCtrl,
                    validator: (v) {
                      if (v!.isEmpty) return 'Required';
                      if (!v.contains('@')) return 'Invalid email';
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: _DeptDropdown(
                          departments: _departments,
                          value: _selectedDepartment,
                          onChanged: (val) {
                            setState(() {
                              _selectedDepartment = val;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: AppTextField(
                          label: 'Phone',
                          controller: _phoneCtrl,
                          validator: (v) =>
                              v!.isEmpty ? 'Required' : null,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  AppTextField(
                    label: 'Leave Days',
                    controller: _leaveCtrl,
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      if (v!.isEmpty) return 'Required';
                      if (int.tryParse(v) == null) return 'Invalid number';
                      return null;
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            if (_successMsg != null)
              Text(_successMsg!,
                  style: const TextStyle(color: Colors.green)),

            if (_errorMsg != null)
              Text(_errorMsg!,
                  style: const TextStyle(color: Colors.red)),

            const SizedBox(height: 24),

            PrimaryButton(
              label: 'Add Employee',
              onPressed: _submit,
              isLoading: _submitting,
              icon: Icons.person_add,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    return GestureDetector(
      onTap: _showImagePicker,
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.accent.withOpacity(0.3)),
        ),
        child: _imageBytes != null
            ? Column(
                children: [
                  Image.memory(_imageBytes!, height: 160),
                  const SizedBox(height: 10),
                  const Text('Tap to change photo'),
                ],
              )
            : const Column(
                children: [
                  Icon(Icons.add_a_photo, size: 40),
                  SizedBox(height: 10),
                  Text('Upload Face Photo'),
                ],
              ),
      ),
    );
  }
}

class _PickOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PickOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 28),
            const SizedBox(height: 8),
            Text(label),
          ],
        ),
      ),
    );
  }
}

class _DeptDropdown extends StatelessWidget {
  final List<String> departments;
  final String? value;
  final ValueChanged<String?> onChanged;

  const _DeptDropdown({
    required this.departments,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      hint: const Text('Department'),
      items: departments
          .map((d) => DropdownMenuItem(value: d, child: Text(d)))
          .toList(),
      onChanged: onChanged,
      validator: (v) => v == null ? 'Select department' : null,
    );
  }
}