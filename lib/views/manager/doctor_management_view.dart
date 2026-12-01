import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/department_model.dart';
import '../../models/doctor_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/mobile_ui.dart';

/// Step 5: Manager Doctors Screen.
/// Supports adding multiple doctors in a clean 2-part form, missing-schedule warning badges,
/// Available/On Leave toggle, Edit, Delete confirmation, and direct prompt to set schedule.
class DoctorManagementView extends StatefulWidget {
  final bool embedded;
  final VoidCallback? onGoToDepartments;
  final void Function(DoctorModel doctor)? onOpenSchedule;

  const DoctorManagementView({
    super.key,
    this.embedded = false,
    this.onGoToDepartments,
    this.onOpenSchedule,
  });

  @override
  State<DoctorManagementView> createState() => _DoctorManagementViewState();
}

class _DoctorManagementViewState extends State<DoctorManagementView> {
  final _searchC = TextEditingController();
  ManagerViewModel get _vm => Get.find<ManagerViewModel>();
  String _query = '';
  int? _filterDeptId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshAll());
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _vm.loadDepartments(),
      _vm.loadDoctors(),
    ]);
  }

  @override
  void dispose() {
    _searchC.dispose();
    super.dispose();
  }

  void _goBack() {
    if (Navigator.canPop(context)) {
      Navigator.of(context).pop();
    } else {
      Get.offAllNamed(AppRoutes.managerDashboard);
    }
  }

  void _goToDepartments() {
    if (widget.onGoToDepartments != null) {
      widget.onGoToDepartments!();
    } else {
      Get.toNamed(AppRoutes.manageDepartments);
    }
  }

  void _openDoctorSchedule(DoctorModel doctor) {
    if (widget.onOpenSchedule != null) {
      widget.onOpenSchedule!(doctor);
      return;
    }
    Get.snackbar(
      'Doctor Schedule',
      'Schedule screen for Dr. ${doctor.name} will open in Step 6.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.primaryExtraLight,
      colorText: AppColors.primaryDark,
    );
  }

  Future<void> _openDoctorForm({DoctorModel? existing}) async {
    if (_vm.departments.isEmpty) {
      await _vm.loadDepartments();
    }
    if (!mounted) return;
    if (_vm.departments.isEmpty) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('Add a Department First'),
          content: const Text(
            'Every doctor must belong to a department in your hospital. Add at least 1 department first.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _goToDepartments();
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              child: const Text(
                'Go to Departments',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
      return;
    }

    final savedDoctor = await showModalBottomSheet<DoctorModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _DoctorFormSheet(vm: _vm, existing: existing),
    );

    if (savedDoctor != null && existing == null && mounted) {
      await _askSetSchedulePrompt(savedDoctor);
    }
  }

  Future<void> _askSetSchedulePrompt(DoctorModel doctor) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text("Set Dr. ${doctor.name}'s schedule now?"),
        content: const Text(
          'Patients can book tokens once this doctor has working days, timings, and fee configured.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'another'),
            child: const Text('Add Another Doctor'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'later'),
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, 'schedule'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text(
              'Set Schedule Now',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    if (choice == 'schedule') {
      _openDoctorSchedule(doctor);
    } else if (choice == 'another' && mounted) {
      await _openDoctorForm();
    }
  }

  Future<void> _confirmDeleteDoctor(DoctorModel doc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Delete Dr. ${doc.name}?'),
        content: const Text(
          'Are you sure you want to remove this doctor? Active future tokens must be handled before deleting.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _vm.deleteDoctor(doc.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = Column(
      children: [
        TurnlyHeroHeader(
          bottomRadius: 26,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Row(
            children: [
              if (!widget.embedded) ...[
                TurnlyBackButton(dark: true, onTap: _goBack),
                const SizedBox(width: 12),
              ],
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Doctors',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Add & manage your hospital doctors',
                      style: TextStyle(fontSize: 12.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openDoctorForm(),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text('Add Doctor'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryDark,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: TextField(
            controller: _searchC,
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search doctors by name or specialty...',
              hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textSecondary,
              ),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchC.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppColors.surface,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
        ),
        Obx(() {
          if (_vm.departments.isEmpty) return const SizedBox.shrink();
          return SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _filterDeptId == null,
                    selectedColor: AppColors.primaryExtraLight,
                    onSelected: (_) => setState(() => _filterDeptId = null),
                  ),
                ),
                ..._vm.departments.map((d) {
                  final id = int.tryParse(d.departmentId);
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(d.name),
                      selected: _filterDeptId != null && _filterDeptId == id,
                      selectedColor: AppColors.primaryExtraLight,
                      onSelected: (_) => setState(
                        () => _filterDeptId = _filterDeptId == id ? null : id,
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        }),
        const SizedBox(height: 6),
        Expanded(
          child: Obx(() {
            if (_vm.isPortalLoading.value && _vm.doctors.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: TurnlyShimmerList(itemCount: 4),
              );
            }
            if (_vm.departments.isEmpty && _vm.doctors.isEmpty) {
              return _buildNoDepartmentState();
            }
            final filtered = _vm.doctors.where((doc) {
              if (_filterDeptId != null && doc.departmentId != _filterDeptId) {
                return false;
              }
              if (_query.isEmpty) return true;
              return doc.name.toLowerCase().contains(_query) ||
                  doc.departmentName.toLowerCase().contains(_query) ||
                  doc.specialization.toLowerCase().contains(_query);
            }).toList();

            if (filtered.isEmpty) {
              return _buildNoDoctorsState();
            }

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _refreshAll,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                itemCount: filtered.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, idx) {
                  final doc = filtered[idx];
                  return _DoctorCard(
                    doctor: doc,
                    onEdit: () => _openDoctorForm(existing: doc),
                    onDelete: () => _confirmDeleteDoctor(doc),
                    onToggleLeave: () => _vm.toggleDoctorLeave(doc),
                    onSchedule: () => _openDoctorSchedule(doc),
                  );
                },
              ),
            );
          }),
        ),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: body,
    );
  }

  Widget _buildNoDepartmentState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: TurnlyCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.primaryExtraLight,
                child: Icon(
                  Icons.apartment_rounded,
                  size: 30,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Add a Department First',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Add at least one hospital department before adding doctors.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              CustomButton(
                label: 'Add a Department',
                onPressed: _goToDepartments,
                icon: Icons.add_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoDoctorsState() {
    final hasFilter = _query.isNotEmpty || _filterDeptId != null;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: TurnlyCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.primaryExtraLight,
                child: Icon(
                  Icons.medical_services_rounded,
                  size: 30,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                hasFilter ? 'No Matching Doctors' : 'No Doctors Added Yet',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                hasFilter
                    ? 'Try clearing filters or add a new doctor.'
                    : 'Tap "+ Add Doctor" to add all doctors in your hospital.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              CustomButton(
                label: '+ Add Doctor',
                onPressed: () => _openDoctorForm(),
                icon: Icons.person_add_alt_1_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  final DoctorModel doctor;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleLeave;
  final VoidCallback onSchedule;

  const _DoctorCard({
    required this.doctor,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleLeave,
    required this.onSchedule,
  });

  Uint8List? _decodePhoto(String raw) {
    if (raw.isEmpty) return null;
    try {
      final clean = raw.contains(',') ? raw.split(',').last : raw;
      return base64Decode(clean);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final photoBytes = _decodePhoto(doctor.photoBase64);
    final missingSchedule = !doctor.hasSchedule;
    final missingFee = doctor.fee <= 0;
    final onLeave = doctor.isOnLeave;

    return TurnlyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primaryExtraLight,
                backgroundImage:
                    photoBytes != null ? MemoryImage(photoBytes) : null,
                child: photoBytes == null
                    ? Text(
                        doctor.name.isNotEmpty
                            ? doctor.name[0].toUpperCase()
                            : 'D',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctor.name.startsWith('Dr.')
                          ? doctor.name
                          : 'Dr. ${doctor.name}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (doctor.departmentName.isNotEmpty)
                          doctor.departmentName,
                        if (doctor.specialization.isNotEmpty)
                          doctor.specialization,
                      ].join(' • '),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        TurnlyStatusPill(
                          label: doctor.fee > 0 ? 'Rs. ${doctor.fee}' : 'Fee missing',
                          bg: doctor.fee > 0
                              ? AppColors.primaryExtraLight
                              : Colors.orange.shade50,
                          textColor: doctor.fee > 0
                              ? AppColors.primaryDark
                              : Colors.orange.shade900,
                        ),
                        TurnlyStatusPill(
                          label: onLeave ? 'On Leave' : 'Available',
                          bg: onLeave
                              ? Colors.orange.shade50
                              : const Color(0xFFE7F7F0),
                          textColor: onLeave
                              ? Colors.orange.shade900
                              : const Color(0xFF0E7A55),
                          showDot: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (missingSchedule || missingFee) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: missingSchedule ? onSchedule : onEdit,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: Colors.amber.shade900,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        missingSchedule
                            ? 'Schedule missing — patients cannot see Dr. ${doctor.name}. Tap to set schedule.'
                            : 'Fee not set — tap Edit to add fee.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: onSchedule,
                  icon: const Icon(Icons.schedule_rounded, size: 17),
                  label: Text(
                    doctor.hasSchedule ? 'Schedule' : 'Set Schedule',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onToggleLeave,
                icon: Icon(
                  onLeave
                      ? Icons.check_circle_outline_rounded
                      : Icons.event_busy_rounded,
                  size: 17,
                  color: onLeave ? AppColors.primary : Colors.orange.shade800,
                ),
                label: Text(
                  onLeave ? 'Set Available' : 'On Leave',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: onLeave ? AppColors.primary : Colors.orange.shade800,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit Doctor',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
              ),
              IconButton(
                tooltip: 'Delete Doctor',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DoctorFormSheet extends StatefulWidget {
  final ManagerViewModel vm;
  final DoctorModel? existing;

  const _DoctorFormSheet({required this.vm, this.existing});

  @override
  State<_DoctorFormSheet> createState() => _DoctorFormSheetState();
}

class _DoctorFormSheetState extends State<_DoctorFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _specC = TextEditingController();
  final _feeC = TextEditingController(text: '1000');
  final _qualC = TextEditingController();
  final _expC = TextEditingController();
  final _pmdcC = TextEditingController();
  final _aboutC = TextEditingController();

  String _gender = 'Male';
  int? _deptId;
  bool _showOptional = false;
  String? _photoBase64;
  Uint8List? _photoBytes;

  @override
  void initState() {
    super.initState();
    final d = widget.existing;
    if (d != null) {
      _nameC.text = d.name;
      _specC.text = d.specialization;
      _feeC.text = d.fee > 0 ? d.fee.toString() : '1000';
      _qualC.text = d.qualification;
      _expC.text = d.experienceYears?.toString() ?? '';
      _pmdcC.text = d.pmdcNumber;
      _aboutC.text = d.about;
      _gender = ['Male', 'Female', 'Other'].contains(d.gender) ? d.gender : 'Male';
      _deptId = d.departmentId;
      _photoBase64 = d.photoBase64.isNotEmpty ? d.photoBase64 : null;
      if (_photoBase64 != null) {
        try {
          final clean = _photoBase64!.contains(',')
              ? _photoBase64!.split(',').last
              : _photoBase64!;
          _photoBytes = base64Decode(clean);
        } catch (_) {}
      }
    } else if (widget.vm.departments.isNotEmpty) {
      _deptId = int.tryParse(widget.vm.departments.first.departmentId);
    }
  }

  @override
  void dispose() {
    _nameC.dispose();
    _specC.dispose();
    _feeC.dispose();
    _qualC.dispose();
    _expC.dispose();
    _pmdcC.dispose();
    _aboutC.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final files = await FilePicker.pickFiles(
        dialogTitle: 'Select Doctor Photo',
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        Get.snackbar(
          'Image too large',
          'Please pick an image smaller than 2 MB.',
        );
        return;
      }
      setState(() {
        _photoBytes = bytes;
        _photoBase64 = 'data:image/png;base64,${base64Encode(bytes)}';
      });
    } catch (_) {
      Get.snackbar('Upload failed', 'Could not read selected photo.');
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_deptId == null) {
      Get.snackbar('Department required', 'Select a department for this doctor.');
      return;
    }
    final payload = <String, dynamic>{
      'name': _nameC.text.trim(),
      'gender': _gender,
      'department_id': _deptId,
      'specialization': _specC.text.trim(),
      'fee': int.tryParse(_feeC.text.trim()) ?? 0,
      'qualification': _qualC.text.trim(),
      if (_expC.text.trim().isNotEmpty)
        'experience_years': int.tryParse(_expC.text.trim()),
      'pmdc_number': _pmdcC.text.trim(),
      'about': _aboutC.text.trim(),
      if (_photoBase64 != null) 'photo_base64': _photoBase64,
    };

    final DoctorModel? saved = widget.existing == null
        ? await widget.vm.createDoctor(payload)
        : await widget.vm.updateDoctor(widget.existing!.id, payload);

    if (saved != null && mounted) {
      Navigator.pop(context, saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.9;
    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD5DCE3),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null ? 'Add Doctor' : 'Edit Doctor',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _pickPhoto,
                          child: CircleAvatar(
                            radius: 30,
                            backgroundColor: AppColors.primaryExtraLight,
                            backgroundImage: _photoBytes != null
                                ? MemoryImage(_photoBytes!)
                                : null,
                            child: _photoBytes == null
                                ? const Icon(
                                    Icons.add_a_photo_rounded,
                                    color: AppColors.primary,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Part 1: Required Info',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'Tap circle to upload doctor photo',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      controller: _nameC,
                      label: 'Doctor Name',
                      hint: 'Dr. Ali Raza',
                      prefixIcon: Icons.person_outline_rounded,
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Enter name' : null,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Gender',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: ['Male', 'Female', 'Other'].map((g) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Center(child: Text(g)),
                              selected: _gender == g,
                              selectedColor: AppColors.primaryExtraLight,
                              onSelected: (_) => setState(() => _gender = g),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Department (This Hospital)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      initialValue: _deptId,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF3F6F9),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: widget.vm.departments.map((DepartmentModel d) {
                        return DropdownMenuItem<int>(
                          value: int.tryParse(d.departmentId) ?? 0,
                          child: Text(d.name),
                        );
                      }).toList(),
                      onChanged: (v) => setState(() => _deptId = v),
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _specC,
                      label: 'Specialization',
                      hint: 'e.g., Child Specialist',
                      prefixIcon: Icons.medical_services_outlined,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter specialization'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _feeC,
                      label: 'Consultation Fee (Rs)',
                      hint: '1500',
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.payments_outlined,
                      validator: (v) {
                        final fee = int.tryParse((v ?? '').trim()) ?? 0;
                        return fee <= 0 ? 'Fee must be greater than 0' : null;
                      },
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Patients see this fee before booking a token.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () =>
                                setState(() => _showOptional = !_showOptional),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Part 2: Optional Details (Qualification, PMDC)',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Icon(
                                  _showOptional
                                      ? Icons.expand_less_rounded
                                      : Icons.expand_more_rounded,
                                  color: AppColors.primary,
                                ),
                              ],
                            ),
                          ),
                          if (_showOptional) ...[
                            const SizedBox(height: 12),
                            CustomTextField(
                              controller: _qualC,
                              label: 'Qualification',
                              hint: 'MBBS, FCPS',
                            ),
                            const SizedBox(height: 10),
                            CustomTextField(
                              controller: _expC,
                              label: 'Experience (Years)',
                              hint: '10',
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: 10),
                            CustomTextField(
                              controller: _pmdcC,
                              label: 'PMDC Number',
                              hint: '54321-P',
                            ),
                            const SizedBox(height: 10),
                            CustomTextField(
                              controller: _aboutC,
                              label: 'About Doctor',
                              hint: 'Short experience summary',
                              textInputAction: TextInputAction.done,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Obx(
                  () => CustomButton(
                    label: widget.existing == null
                        ? 'Save Doctor'
                        : 'Save Changes',
                    isLoading: widget.vm.isPortalLoading.value,
                    onPressed: _save,
                    icon: Icons.check_rounded,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
