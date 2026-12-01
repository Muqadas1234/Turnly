import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/doctor_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/mobile_ui.dart';
import 'widgets/doctor_editor_sheet.dart';

/// 2-Step Post-Approval Manager Portal Setup Flow matching Screens 1–4:
/// Step 1 of 2: Hospital Info & Booking Rules
/// Step 2 of 2: Add Doctors (with inline Department sheet & unified Timing) <-> Doctors List -> Finish Setup
class SetupFlowView extends StatefulWidget {
  const SetupFlowView({super.key});

  @override
  State<SetupFlowView> createState() => _SetupFlowViewState();
}

class _SetupFlowViewState extends State<SetupFlowView> {
  ManagerViewModel get _vm => Get.isRegistered<ManagerViewModel>()
      ? Get.find<ManagerViewModel>()
      : Get.put(ManagerViewModel(), permanent: true);
  int _step = 1; // 1 = Hospital Info, 2 = Doctors
  bool _showingDoctorsSummary = false;
  DoctorModel? _editingDoctor;

  // Step 1 controllers
  final _step1Key = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _addressC = TextEditingController();
  final _cityC = TextEditingController();
  final _phoneC = TextEditingController();
  final _emergencyC = TextEditingController();
  final _walkinC = TextEditingController(text: '4');

  TimeOfDay _opens = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _closes = const TimeOfDay(hour: 22, minute: 0);
  int _advanceDays = 3;
  final Set<String> _facilities = {'Emergency', 'Pharmacy', 'Lab'};
  String? _logoBase64;
  String? _logoName;
  Uint8List? _logoBytes;

  static const List<String> _facilityOptions = [
    'Emergency',
    'Pharmacy',
    'Lab',
    'Parking',
    'Ambulance',
  ];

  @override
  void initState() {
    super.initState();
    _prefillHospital();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.wait([
        _vm.loadMasterDepartments(),
        _vm.loadDepartments(),
        _vm.loadDoctors(),
      ]);
      if (mounted && _vm.doctors.isNotEmpty) {
        setState(() => _showingDoctorsSummary = true);
      }
    });
  }

  void _prefillHospital() {
    final h = _vm.currentHospital.value;
    if (h == null) return;
    _nameC.text = h.name;
    _addressC.text = h.address;
    _cityC.text = h.city;
    _phoneC.text = h.phone;
    _emergencyC.text = h.emergencyPhone;
    if (h.facilities.isNotEmpty) {
      _facilities
        ..clear()
        ..addAll(h.facilities);
    }
  }

  @override
  void dispose() {
    _nameC.dispose();
    _addressC.dispose();
    _cityC.dispose();
    _phoneC.dispose();
    _emergencyC.dispose();
    _walkinC.dispose();
    super.dispose();
  }

  String _fmt12(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  Future<void> _pickLogo() async {
    try {
      final files = await FilePicker.pickFiles(
        dialogTitle: 'Upload Hospital Logo',
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      final bytes = await file.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        Get.snackbar('Image too large', 'Choose a logo smaller than 2 MB.');
        return;
      }
      setState(() {
        _logoBytes = bytes;
        _logoName = file.name;
        _logoBase64 = 'data:image/png;base64,${base64Encode(bytes)}';
      });
    } catch (_) {
      Get.snackbar('Upload failed', 'Could not read selected image.');
    }
  }

  Future<void> _saveStep1AndNext() async {
    if (!_step1Key.currentState!.validate()) return;
    _vm.defaultWalkinTokens.value = int.tryParse(_walkinC.text.trim()) ?? 4;
    _vm.defaultAdvanceBookingDays.value = _advanceDays;

    final ok = await _vm.updateHospitalProfile({
      'name': _nameC.text.trim(),
      'address': _addressC.text.trim(),
      'city': _cityC.text.trim(),
      'phone': _phoneC.text.trim(),
      'emergency_phone': _emergencyC.text.trim(),
      'opd_timings': '${_fmt12(_opens)} - ${_fmt12(_closes)}',
      'facilities': _facilities.toList(),
      if (_logoBase64 != null) 'logo_base64': _logoBase64,
      if (_logoName != null) 'logo_name': _logoName,
    }, silent: true);

    if (ok && mounted) {
      setState(() {
        _step = 2;
        _showingDoctorsSummary = _vm.doctors.isNotEmpty;
      });
    }
  }

  Future<void> _finishSetup() async {
    await _vm.completeSetupWizard();
    Get.offAllNamed(AppRoutes.managerDashboard);
  }

  @override
  Widget build(BuildContext context) {
    final title = _step == 1
        ? 'Hospital Info'
        : (_showingDoctorsSummary
            ? 'Doctors (${_vm.doctors.length} added)'
            : (_editingDoctor != null
                ? 'Edit Doctor'
                : 'Add Doctor ${_vm.doctors.length + 1}'));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 24,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (_step == 2)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: TurnlyBackButton(
                          dark: true,
                          onTap: () {
                            if (_editingDoctor != null ||
                                (!_showingDoctorsSummary &&
                                    _vm.doctors.isNotEmpty)) {
                              setState(() {
                                _editingDoctor = null;
                                _showingDoctorsSummary = true;
                              });
                            } else {
                              setState(() => _step = 1);
                            }
                          },
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Step $_step of 2',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white70,
                            ),
                          ),
                          Obx(() {
                            final docCount = _vm.doctors.length;
                            return Text(
                              _step == 2 && _showingDoctorsSummary
                                  ? 'Doctors ($docCount added)'
                                  : title,
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _finishSetup,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Skip',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _step == 1 ? 0.5 : 1.0,
                    minHeight: 5,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: _step == 1 ? _buildStep1HospitalInfo() : _buildStep2Doctors(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1HospitalInfo() {
    return Form(
      key: _step1Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TurnlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: AppColors.primaryExtraLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _logoBytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.memory(_logoBytes!, fit: BoxFit.cover),
                            )
                          : const Center(
                              child: Text(
                                'Logo',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: _pickLogo,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryDark,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(_logoName ?? 'Upload logo'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _nameC,
                  label: 'Hospital name',
                  hint: 'Shifa Care Hospital',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _addressC,
                  label: 'Address',
                  hint: 'Main Shahrah-e-Faisal',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _cityC,
                  label: 'City',
                  hint: 'Karachi',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: _phoneC,
                        label: 'Phone',
                        hint: '021-3456789',
                        keyboardType: TextInputType.phone,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Required'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CustomTextField(
                        controller: _emergencyC,
                        label: 'Emergency no.',
                        hint: '021-3456700',
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'OPD TIMING',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          TurnlyCard(
            child: Row(
              children: [
                Expanded(
                  child: _TimePill(
                    label: 'Opens',
                    value: _fmt12(_opens),
                    onTap: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: _opens,
                      );
                      if (t != null) setState(() => _opens = t);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TimePill(
                    label: 'Closes',
                    value: _fmt12(_closes),
                    onTap: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: _closes,
                      );
                      if (t != null) setState(() => _closes = t);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'FACILITIES',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _facilityOptions.map((fac) {
              final on = _facilities.contains(fac);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (on) {
                      _facilities.remove(fac);
                    } else {
                      _facilities.add(fac);
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: on ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: on ? AppColors.primary : AppColors.border,
                    ),
                  ),
                  child: Text(
                    fac,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: on ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Text(
            'BOOKING RULES (FOR ALL DOCTORS)',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          TurnlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomTextField(
                  controller: _walkinC,
                  label: 'Walk-in tokens per doctor, per day',
                  hint: '4',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 5),
                const Text(
                  'Kept aside for patients who come to the hospital',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Patients can book ahead',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [1, 2, 3, 7].map((d) {
                    final on = _advanceDays == d;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: d == 7 ? 0 : 6),
                        child: InkWell(
                          onTap: () => setState(() => _advanceDays = d),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: on
                                  ? AppColors.primary
                                  : const Color(0xFFF3F6F9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Text(
                                d == 1 ? '1 day' : '$d days',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: on ? Colors.white : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Obx(
            () => CustomButton(
              label: 'Next: Add Doctors',
              isLoading: _vm.isPortalLoading.value,
              onPressed: _saveStep1AndNext,
              icon: Icons.arrow_forward_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2Doctors() {
    if (_showingDoctorsSummary && _editingDoctor == null) {
      return Obx(() {
        final docs = _vm.doctors;
        final isSaving = _vm.isPortalLoading.value;
        return Column(
          children: [
            ...docs.map((doc) {
              final scheduleSummary = doc.hasSchedule
                  ? '${doc.scheduleDays.join(', ')} · ${doc.dailyTokenLimit} tokens/day'
                  : 'Patients cannot see ${doc.gender == 'Female' ? 'her' : 'him'} until timing is set.';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TurnlyCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              doc.name.startsWith('Dr.')
                                  ? doc.name
                                  : 'Dr. ${doc.name}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          TurnlyStatusPill(
                            label: doc.hasSchedule
                                ? (doc.isOnLeave ? 'On Leave' : 'Active')
                                : 'Timing missing',
                            bg: doc.hasSchedule
                                ? const Color(0xFFE7F7F0)
                                : Colors.amber.shade50,
                            textColor: doc.hasSchedule
                                ? const Color(0xFF0E7A55)
                                : Colors.amber.shade900,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${doc.departmentName}, Rs ${doc.fee}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        scheduleSummary,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: doc.hasSchedule
                              ? AppColors.textSecondary
                              : Colors.amber.shade900,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: () => setState(() {
                              _editingDoctor = doc;
                              _showingDoctorsSummary = false;
                            }),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textPrimary,
                              side: const BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(doc.hasSchedule ? 'Edit' : 'Set timing'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () => Get.toNamed(
                              AppRoutes.leaveHolidays,
                              arguments: doc,
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textPrimary,
                              side: const BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text('Leave'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 6),
            InkWell(
              onTap: () => setState(() {
                _editingDoctor = null;
                _showingDoctorsSummary = false;
              }),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.5),
                  ),
                ),
                child: const Center(
                  child: Text(
                    '+ Add Another Doctor',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            CustomButton(
              label: 'Finish Setup',
              isLoading: isSaving,
              onPressed: _finishSetup,
              icon: Icons.check_rounded,
            ),
          ],
        );
      });
    }

    return DoctorEditorContent(
      vm: _vm,
      existing: _editingDoctor,
      doctorIndexLabel: _vm.doctors.length + 1,
      onSavedAndAddAnother: () {
        setState(() => _editingDoctor = null);
      },
      onSavedAndDone: () {
        setState(() {
          _editingDoctor = null;
          _showingDoctorsSummary = true;
        });
      },
    );
  }
}

class _TimePill extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _TimePill({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F6F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE7EDF3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
