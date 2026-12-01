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

/// First-time 4-step Setup Wizard shown to an approved Manager until setup is completed.
/// Step 1: Hospital Info | Step 2: Departments | Step 3: Doctors | Step 4: Doctor Schedule
class SetupWizardView extends StatefulWidget {
  const SetupWizardView({super.key});

  @override
  State<SetupWizardView> createState() => _SetupWizardViewState();
}

class _SetupWizardViewState extends State<SetupWizardView> {
  final ManagerViewModel _vm = Get.find<ManagerViewModel>();
  int _step = 1;

  // ---- Step 1: Hospital Info ----
  final _step1FormKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _addressC = TextEditingController();
  final _cityC = TextEditingController();
  final _phoneC = TextEditingController();
  final _emergencyC = TextEditingController();
  final _descC = TextEditingController();
  TimeOfDay _opdOpen = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _opdClose = const TimeOfDay(hour: 20, minute: 0);
  String? _logoBase64;
  String? _logoName;
  Uint8List? _logoBytes;
  final Set<String> _selectedFacilities = <String>{'Emergency 24/7', 'Pharmacy'};

  static const List<String> _allFacilities = [
    'Emergency 24/7',
    'Pharmacy',
    'Lab / Diagnostics',
    'Parking',
    'Wheelchair Access',
    'Waiting Lounge',
  ];

  // ---- Step 2: Departments ----
  final _deptSearchC = TextEditingController();
  final Set<int> _pickedMasterIds = <int>{};

  // ---- Step 3: Doctor (2-part) ----
  final _step3FormKey = GlobalKey<FormState>();
  final _docNameC = TextEditingController();
  final _docSpecC = TextEditingController();
  final _docFeeC = TextEditingController(text: '1000');
  final _docQualC = TextEditingController();
  final _docExpC = TextEditingController();
  final _docPmdcC = TextEditingController();
  final _docAboutC = TextEditingController();
  String _docGender = 'Male';
  int? _docDepartmentId;
  bool _showOptionalDoc = false;
  String? _docPhotoBase64;
  Uint8List? _docPhotoBytes;
  DoctorModel? _wizardDoctor;

  // ---- Step 4: Doctor Schedule ----
  static const List<String> _weekDays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  String _activeDay = 'Mon';
  int _slotMinutes = 10;
  int _walkinReserve = 2;
  int _advanceDays = 3;
  final Map<String, List<_ShiftDraft>> _dayShifts = {
    'Mon': [_ShiftDraft()],
    'Tue': [_ShiftDraft()],
    'Wed': [_ShiftDraft()],
    'Thu': [_ShiftDraft()],
    'Fri': [_ShiftDraft()],
  };
  final _tokensOverrideC = TextEditingController();

  @override
  void initState() {
    super.initState();
    _prefillHospitalFields();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.wait([
        _vm.loadMasterDepartments(),
        _vm.loadDepartments(),
        _vm.loadDoctors(),
      ]);
      if (mounted && _vm.departments.isNotEmpty && _docDepartmentId == null) {
        setState(() {
          _docDepartmentId = int.tryParse(_vm.departments.first.departmentId);
        });
      }
      if (mounted && _vm.doctors.isNotEmpty && _wizardDoctor == null) {
        setState(() => _wizardDoctor = _vm.doctors.first);
      }
      _syncTokenCountField();
    });
  }

  void _prefillHospitalFields() {
    final h = _vm.currentHospital.value;
    if (h == null) return;
    _nameC.text = h.name;
    _addressC.text = h.address;
    _cityC.text = h.city;
    _phoneC.text = h.phone;
    _emergencyC.text = h.emergencyPhone;
    _descC.text = h.description;
    if (h.facilities.isNotEmpty) {
      _selectedFacilities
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
    _descC.dispose();
    _deptSearchC.dispose();
    _docNameC.dispose();
    _docSpecC.dispose();
    _docFeeC.dispose();
    _docQualC.dispose();
    _docExpC.dispose();
    _docPmdcC.dispose();
    _docAboutC.dispose();
    _tokensOverrideC.dispose();
    super.dispose();
  }

  String _formatTimeOfDay(TimeOfDay t) {
    final hour12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final min = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour12:$min $period';
  }

  String _to24Hour(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickImage({required bool forHospitalLogo}) async {
    try {
      final files = await FilePicker.pickFiles(
        dialogTitle: forHospitalLogo ? 'Select Hospital Logo' : 'Select Photo',
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      final bytes = await file.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        Get.snackbar(
          'Image too large',
          'Please pick an image smaller than 2 MB.',
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade900,
        );
        return;
      }
      final b64 = 'data:image/png;base64,${base64Encode(bytes)}';
      setState(() {
        if (forHospitalLogo) {
          _logoBytes = bytes;
          _logoBase64 = b64;
          _logoName = file.name;
        } else {
          _docPhotoBytes = bytes;
          _docPhotoBase64 = b64;
        }
      });
    } catch (_) {
      Get.snackbar('Upload failed', 'Could not read the selected image.');
    }
  }

  Future<void> _skipEntireWizard() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Skip Setup Wizard?'),
        content: const Text(
          'You can finish hospital info, departments, doctors and schedules anytime from the Dashboard.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Continue Setup'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Go to Dashboard', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _vm.completeSetupWizard();
      Get.offAllNamed(AppRoutes.managerDashboard);
    }
  }

  // ---- Step Transitions & Saves ----
  Future<void> _saveStep1AndNext() async {
    if (!_step1FormKey.currentState!.validate()) return;
    final opdString =
        '${_formatTimeOfDay(_opdOpen)} - ${_formatTimeOfDay(_opdClose)}';
    final ok = await _vm.updateHospitalProfile({
      'name': _nameC.text.trim(),
      'address': _addressC.text.trim(),
      'city': _cityC.text.trim(),
      'phone': _phoneC.text.trim(),
      'emergency_phone': _emergencyC.text.trim(),
      'opd_timings': opdString,
      'facilities': _selectedFacilities.toList(),
      'description': _descC.text.trim(),
      if (_logoBase64 != null) 'logo_base64': _logoBase64,
      if (_logoName != null) 'logo_name': _logoName,
    }, silent: true);
    if (ok && mounted) {
      setState(() => _step = 2);
    }
  }

  Future<void> _saveStep2AndNext() async {
    if (_pickedMasterIds.isNotEmpty) {
      final ok = await _vm.addDepartmentsBulk(_pickedMasterIds.toList());
      if (!ok) return;
      _pickedMasterIds.clear();
    } else if (_vm.departments.isEmpty) {
      Get.snackbar(
        'Select at least 1 department',
        'Tap departments below or tap "Skip step" to add them later.',
        backgroundColor: Colors.orange.shade50,
        colorText: Colors.orange.shade900,
      );
      return;
    }
    if (mounted) {
      setState(() {
        if (_vm.departments.isNotEmpty) {
          _docDepartmentId ??= int.tryParse(_vm.departments.first.departmentId);
        }
        _step = 3;
      });
    }
  }

  Future<void> _showOtherDeptDialog() async {
    final nameC = TextEditingController();
    final descC = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Request Other Department'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Missing a specialty? Send it to Admin for quick approval.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: nameC,
              label: 'Department Name',
              hint: 'e.g., Rheumatology',
            ),
            const SizedBox(height: 10),
            CustomTextField(
              controller: descC,
              label: 'Short Note (Optional)',
              hint: 'Brief purpose',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameC.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Send Request', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (submitted == true && nameC.text.trim().isNotEmpty) {
      await _vm.requestOtherDepartment(
        name: nameC.text.trim(),
        description: descC.text.trim(),
      );
    }
    nameC.dispose();
    descC.dispose();
  }

  Future<void> _saveStep3AndNext() async {
    if (_vm.departments.isEmpty) {
      setState(() => _step = 2);
      return;
    }
    if (!_step3FormKey.currentState!.validate()) return;
    if (_docDepartmentId == null) {
      Get.snackbar('Select Department', 'Please choose a department first.');
      return;
    }
    final fee = int.tryParse(_docFeeC.text.trim()) ?? 0;
    final exp = int.tryParse(_docExpC.text.trim());
    final created = await _vm.createDoctor({
      'name': _docNameC.text.trim(),
      'gender': _docGender,
      'department_id': _docDepartmentId,
      'specialization': _docSpecC.text.trim(),
      'fee': fee,
      if (_docQualC.text.trim().isNotEmpty)
        'qualification': _docQualC.text.trim(),
      if (exp != null) 'experience_years': exp,
      if (_docPmdcC.text.trim().isNotEmpty)
        'pmdc_number': _docPmdcC.text.trim(),
      if (_docAboutC.text.trim().isNotEmpty) 'about': _docAboutC.text.trim(),
      if (_docPhotoBase64 != null) 'photo_base64': _docPhotoBase64,
    });
    if (created != null && mounted) {
      setState(() {
        _wizardDoctor = created;
        _step = 4;
      });
      _syncTokenCountField();
    }
  }

  int _calculateDayTokens(String day) {
    final shifts = _dayShifts[day] ?? const [];
    var total = 0;
    for (final s in shifts) {
      final startMins = s.start.hour * 60 + s.start.minute;
      final endMins = s.end.hour * 60 + s.end.minute;
      if (endMins > startMins && _slotMinutes > 0) {
        total += (endMins - startMins) ~/ _slotMinutes;
      }
    }
    return total > 0 ? total : 0;
  }

  void _syncTokenCountField() {
    final calc = _calculateDayTokens(_activeDay);
    _tokensOverrideC.text = calc.toString();
  }

  void _copyActiveDayToAll() {
    final template = _dayShifts[_activeDay];
    if (template == null || template.isEmpty) return;
    setState(() {
      for (final d in _weekDays) {
        _dayShifts[d] = template
            .map((s) => _ShiftDraft(start: s.start, end: s.end))
            .toList();
      }
    });
    Get.snackbar(
      'Copied',
      '$_activeDay timings copied to all 7 days.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.shade50,
      colorText: Colors.green.shade900,
    );
  }

  Future<void> _saveStep4AndFinish() async {
    final targetDoctor =
        _wizardDoctor ?? (_vm.doctors.isNotEmpty ? _vm.doctors.first : null);
    if (targetDoctor != null) {
      final shiftsPayload = <Map<String, dynamic>>[];
      for (final day in _weekDays) {
        final list = _dayShifts[day];
        if (list == null || list.isEmpty) continue;
        for (var i = 0; i < list.length; i++) {
          final s = list[i];
          final startMins = s.start.hour * 60 + s.start.minute;
          final endMins = s.end.hour * 60 + s.end.minute;
          if (endMins <= startMins) {
            Get.snackbar(
              'Invalid time ($day)',
              'End time must be after start time.',
              backgroundColor: Colors.red.shade50,
              colorText: Colors.red.shade900,
            );
            return;
          }
          final autoTokens = (endMins - startMins) ~/ _slotMinutes;
          final customPerDay = int.tryParse(_tokensOverrideC.text.trim());
          final perShiftTokens = (day == _activeDay &&
                  i == 0 &&
                  customPerDay != null &&
                  customPerDay > 0 &&
                  list.length == 1)
              ? customPerDay
              : (autoTokens > 0 ? autoTokens : 1);

          shiftsPayload.add({
            'day_of_week': day,
            'shift_index': i + 1,
            'start_time': _to24Hour(s.start),
            'end_time': _to24Hour(s.end),
            'slot_minutes': _slotMinutes,
            'total_tokens': perShiftTokens,
            'walkin_reserve': _walkinReserve,
            'advance_booking_days': _advanceDays,
          });
        }
      }
      if (shiftsPayload.isEmpty) {
        Get.snackbar(
          'Select at least 1 day',
          'Tap a day (Mon–Sun) and set timings, or tap Skip.',
          backgroundColor: Colors.orange.shade50,
          colorText: Colors.orange.shade900,
        );
        return;
      }
      final saved = await _vm.saveDoctorSchedules(targetDoctor.id, shiftsPayload);
      if (!saved) return;
    }

    await _vm.completeSetupWizard();
    Get.offAllNamed(AppRoutes.managerDashboard);
  }

  // ---- UI ----
  @override
  Widget build(BuildContext context) {
    const stepTitles = [
      'Hospital Info',
      'Add Departments',
      'Add First Doctor',
      'Doctor Schedule',
    ];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hospital Setup',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Step $_step of 4 — ${stepTitles[_step - 1]}',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _skipEntireWizard,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Skip',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          _buildProgressBar(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _buildCurrentStepBody(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      color: AppColors.surface,
      child: Column(
        children: [
          Row(
            children: List.generate(4, (idx) {
              final stepNum = idx + 1;
              final active = stepNum <= _step;
              return Expanded(
                child: Container(
                  height: 7,
                  margin: EdgeInsets.only(right: idx < 3 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : const Color(0xFFE1E8EE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Step $_step of 4',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              if (_step > 1)
                GestureDetector(
                  onTap: () => setState(() => _step -= 1),
                  child: const Text(
                    '← Back',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStepBody() {
    switch (_step) {
      case 1:
        return _buildStep1HospitalInfo();
      case 2:
        return _buildStep2Departments();
      case 3:
        return _buildStep3Doctor();
      default:
        return _buildStep4Schedule();
    }
  }

  Widget _fieldHint(String text) => Padding(
        padding: const EdgeInsets.only(top: 5, left: 4),
        child: Text(
          text,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      );

  // ---------------- STEP 1: HOSPITAL INFO ----------------
  Widget _buildStep1HospitalInfo() {
    return Form(
      key: _step1FormKey,
      child: Column(
        key: const ValueKey('step1'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TurnlyCard(
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => _pickImage(forHospitalLogo: true),
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: AppColors.primaryExtraLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: _logoBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Image.memory(_logoBytes!, fit: BoxFit.cover),
                          )
                        : const Icon(
                            Icons.add_a_photo_rounded,
                            color: AppColors.primary,
                            size: 28,
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hospital Logo',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _logoName ?? 'Tap the box to upload logo (PNG/JPG)',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TurnlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomTextField(
                  controller: _nameC,
                  label: 'Hospital Name',
                  hint: 'e.g., City Care Hospital',
                  prefixIcon: Icons.local_hospital_rounded,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter hospital name' : null,
                ),
                _fieldHint('Patients see this name when booking tokens.'),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _addressC,
                  label: 'Street Address',
                  hint: 'Main Boulevard, Sector G-9',
                  prefixIcon: Icons.location_on_outlined,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter address' : null,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _cityC,
                  label: 'City',
                  hint: 'e.g., Sukkur / Lahore',
                  prefixIcon: Icons.location_city_rounded,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter city' : null,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _phoneC,
                  label: 'Reception Phone',
                  hint: '0300-1234567',
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icons.phone_outlined,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter phone number' : null,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _emergencyC,
                  label: 'Emergency Number',
                  hint: '071-5551122',
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icons.emergency_outlined,
                ),
                _fieldHint('Shown on your hospital profile for urgent calls.'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TurnlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'OPD Timings',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                _fieldHint('Tap to pick opening and closing hours.'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _TimeButton(
                        label: 'Opens',
                        value: _formatTimeOfDay(_opdOpen),
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _opdOpen,
                          );
                          if (picked != null) setState(() => _opdOpen = picked);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TimeButton(
                        label: 'Closes',
                        value: _formatTimeOfDay(_opdClose),
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _opdClose,
                          );
                          if (picked != null) setState(() => _opdClose = picked);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Available Facilities',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _allFacilities.map((fac) {
                    final selected = _selectedFacilities.contains(fac);
                    return FilterChip(
                      selected: selected,
                      label: Text(fac),
                      selectedColor: AppColors.primaryExtraLight,
                      checkmarkColor: AppColors.primary,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? AppColors.primaryDark
                            : AppColors.textSecondary,
                      ),
                      onSelected: (v) {
                        setState(() {
                          if (v) {
                            _selectedFacilities.add(fac);
                          } else {
                            _selectedFacilities.remove(fac);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _descC,
                  label: 'Short Description (Optional)',
                  hint: 'Multi-specialty hospital with 24/7 emergency...',
                  prefixIcon: Icons.notes_rounded,
                  textInputAction: TextInputAction.done,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Obx(
            () => CustomButton(
              label: 'Save & Next (Step 2 of 4)',
              isLoading: _vm.isPortalLoading.value,
              onPressed: _saveStep1AndNext,
              icon: Icons.arrow_forward_rounded,
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: () => setState(() => _step = 2),
              child: const Text(
                'Skip this step for now',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- STEP 2: DEPARTMENTS ----------------
  Widget _buildStep2Departments() {
    return Column(
      key: const ValueKey('step2'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TurnlyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose Hospital Departments',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Tap departments your hospital offers. No typing required.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _deptSearchC,
                label: 'Search Master List',
                hint: 'Search Cardiology, Eye, Dental...',
                prefixIcon: Icons.search_rounded,
                onChanged: (q) => _vm.loadMasterDepartments(search: q),
              ),
              const SizedBox(height: 12),
              Obx(() {
                final items = _vm.masterDepartments;
                if (_vm.isPortalLoading.value && items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No matching departments found.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  );
                }
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: items.map((m) {
                    final added = m.alreadyAdded;
                    final picked = _pickedMasterIds.contains(m.id);
                    return FilterChip(
                      selected: added || picked,
                      selectedColor: added
                          ? const Color(0xFFE7EDF3)
                          : AppColors.primaryExtraLight,
                      checkmarkColor:
                          added ? AppColors.textSecondary : AppColors.primary,
                      label: Text(
                        added ? '${m.name} ✓' : m.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: added
                              ? AppColors.textSecondary
                              : (picked
                                  ? AppColors.primaryDark
                                  : AppColors.textPrimary),
                        ),
                      ),
                      onSelected: added
                          ? null
                          : (val) {
                              setState(() {
                                if (val) {
                                  _pickedMasterIds.add(m.id);
                                } else {
                                  _pickedMasterIds.remove(m.id);
                                }
                              });
                            },
                    );
                  }).toList(),
                );
              }),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _showOtherDeptDialog,
                icon: const Icon(Icons.add_circle_outline_rounded),
                label: const Text('Other Department (Request Admin)'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Obx(() {
          if (_vm.departments.isEmpty) return const SizedBox.shrink();
          return TurnlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Added to Hospital (${_vm.departments.length})',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _vm.departments.map((d) {
                    return Chip(
                      label: Text(
                        d.isPendingApproval ? '${d.name} (Pending)' : d.name,
                        style: const TextStyle(fontSize: 12),
                      ),
                      backgroundColor: d.isPendingApproval
                          ? Colors.orange.shade50
                          : AppColors.primaryExtraLight,
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 20),
        Obx(
          () => CustomButton(
            label: _pickedMasterIds.isNotEmpty
                ? 'Add ${_pickedMasterIds.length} & Next (Step 3 of 4)'
                : 'Next: Add Doctor (Step 3 of 4)',
            isLoading: _vm.isPortalLoading.value,
            onPressed: _saveStep2AndNext,
            icon: Icons.arrow_forward_rounded,
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => setState(() => _step = 3),
            child: const Text(
              'Skip this step',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------- STEP 3: DOCTOR (2-PART) ----------------
  Widget _buildStep3Doctor() {
    return Obx(() {
      if (_vm.departments.isEmpty) {
        return TurnlyCard(
          key: const ValueKey('step3_empty'),
          child: Column(
            children: [
              const Icon(
                Icons.apartment_rounded,
                size: 48,
                color: AppColors.primary,
              ),
              const SizedBox(height: 12),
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
                'Doctors must belong to one of your hospital departments.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              CustomButton(
                label: 'Go Back & Add Department',
                onPressed: () => setState(() => _step = 2),
                icon: Icons.arrow_back_rounded,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => setState(() => _step = 4),
                child: const Text('Skip to Finish'),
              ),
            ],
          ),
        );
      }

      return Form(
        key: _step3FormKey,
        child: Column(
          key: const ValueKey('step3'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TurnlyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => _pickImage(forHospitalLogo: false),
                        child: CircleAvatar(
                          radius: 30,
                          backgroundColor: AppColors.primaryExtraLight,
                          backgroundImage: _docPhotoBytes != null
                              ? MemoryImage(_docPhotoBytes!)
                              : null,
                          child: _docPhotoBytes == null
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
                              'Part 1: Required Doctor Info',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Tap circle to add doctor photo',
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
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _docNameC,
                    label: 'Doctor Full Name',
                    hint: 'Dr. Ayesha Khan',
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Enter doctor name' : null,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Gender',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: ['Male', 'Female', 'Other'].map((g) {
                      final active = _docGender == g;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Center(child: Text(g)),
                            selected: active,
                            selectedColor: AppColors.primaryExtraLight,
                            onSelected: (_) => setState(() => _docGender = g),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Department (Your Hospital)',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: _docDepartmentId,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF3F6F9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: _vm.departments.map((DepartmentModel d) {
                      final id = int.tryParse(d.departmentId) ?? 0;
                      return DropdownMenuItem<int>(
                        value: id,
                        child: Text(d.name),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _docDepartmentId = val),
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _docSpecC,
                    label: 'Specialization',
                    hint: 'e.g., Heart Specialist',
                    prefixIcon: Icons.medical_services_outlined,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter specialization'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _docFeeC,
                    label: 'Consultation Fee (Rs)',
                    hint: '1500',
                    keyboardType: TextInputType.number,
                    prefixIcon: Icons.payments_outlined,
                    validator: (v) {
                      final fee = int.tryParse((v ?? '').trim()) ?? 0;
                      return fee <= 0 ? 'Fee must be greater than 0' : null;
                    },
                  ),
                  _fieldHint('Patients see fee & department before booking.'),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TurnlyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () =>
                        setState(() => _showOptionalDoc = !_showOptionalDoc),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Part 2: Optional Details (Qualification, PMDC)',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          _showOptionalDoc
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                  if (_showOptionalDoc) ...[
                    const SizedBox(height: 14),
                    CustomTextField(
                      controller: _docQualC,
                      label: 'Qualification',
                      hint: 'MBBS, FCPS',
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _docExpC,
                      label: 'Experience (Years)',
                      hint: '8',
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _docPmdcC,
                      label: 'PMDC Number',
                      hint: '12345-S',
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _docAboutC,
                      label: 'About Doctor',
                      hint: 'Short bio for patients',
                      textInputAction: TextInputAction.done,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            CustomButton(
              label: 'Save Doctor & Set Schedule (Step 4 of 4)',
              isLoading: _vm.isPortalLoading.value,
              onPressed: _saveStep3AndNext,
              icon: Icons.arrow_forward_rounded,
            ),
            const SizedBox(height: 10),
            Center(
              child: TextButton(
                onPressed: () => setState(() => _step = 4),
                child: const Text(
                  'Skip this step',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  // ---------------- STEP 4: VISUAL SCHEDULE ----------------
  Widget _buildStep4Schedule() {
    final activeShifts = _dayShifts[_activeDay] ?? const [];
    final docName = _wizardDoctor?.name ??
        (_vm.doctors.isNotEmpty ? _vm.doctors.first.name : null);

    return Column(
      key: const ValueKey('step4'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TurnlyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                docName != null
                    ? 'Schedule for Dr. $docName'
                    : 'No Doctor Added Yet',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                docName != null
                    ? 'Tap days to enable, set times, and pick patient duration.'
                    : 'You can finish setup now and add doctors from the Dashboard.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              if (docName != null) ...[
                const SizedBox(height: 14),
                const Text(
                  'Select Working Days',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _weekDays.map((day) {
                    final enabled = (_dayShifts[day] ?? const []).isNotEmpty;
                    final focused = _activeDay == day;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (!enabled) {
                            _dayShifts[day] = [_ShiftDraft()];
                          }
                          _activeDay = day;
                          _syncTokenCountField();
                        });
                      },
                      onLongPress: () {
                        setState(() {
                          _dayShifts.remove(day);
                          _syncTokenCountField();
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: focused
                              ? AppColors.primary
                              : (enabled
                                  ? AppColors.primaryExtraLight
                                  : const Color(0xFFF1F5F9)),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: focused
                                ? AppColors.primary
                                : (enabled
                                    ? AppColors.primary.withValues(alpha: 0.4)
                                    : Colors.transparent),
                          ),
                        ),
                        child: Text(
                          day,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: focused
                                ? Colors.white
                                : (enabled
                                    ? AppColors.primaryDark
                                    : AppColors.textSecondary),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                _fieldHint('Tap a day to edit its shifts. Long-press to turn a day off.'),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$_activeDay Shifts',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          final list = _dayShifts.putIfAbsent(_activeDay, () => []);
                          list.add(
                            _ShiftDraft(
                              start: const TimeOfDay(hour: 17, minute: 0),
                              end: const TimeOfDay(hour: 21, minute: 0),
                            ),
                          );
                          _syncTokenCountField();
                        });
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('+ Add Shift'),
                    ),
                  ],
                ),
                ...List.generate(activeShifts.length, (i) {
                  final shift = activeShifts[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: _TimeButton(
                            label: 'From',
                            value: _formatTimeOfDay(shift.start),
                            onTap: () async {
                              final t = await showTimePicker(
                                context: context,
                                initialTime: shift.start,
                              );
                              if (t != null) {
                                setState(() {
                                  shift.start = t;
                                  _syncTokenCountField();
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _TimeButton(
                            label: 'To',
                            value: _formatTimeOfDay(shift.end),
                            onTap: () async {
                              final t = await showTimePicker(
                                context: context,
                                initialTime: shift.end,
                              );
                              if (t != null) {
                                setState(() {
                                  shift.end = t;
                                  _syncTokenCountField();
                                });
                              }
                            },
                          ),
                        ),
                        if (activeShifts.length > 1)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.error),
                            onPressed: () {
                              setState(() {
                                activeShifts.removeAt(i);
                                _syncTokenCountField();
                              });
                            },
                          ),
                      ],
                    ),
                  );
                }),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _copyActiveDayToAll,
                    icon: const Icon(Icons.copy_all_rounded, size: 18),
                    label: const Text('Copy to all days'),
                  ),
                ),
                const Divider(height: 22),
                const Text(
                  'Per Patient Time',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [5, 10, 15, 20].map((mins) {
                    final selected = _slotMinutes == mins;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Center(child: Text('$mins min')),
                          selected: selected,
                          selectedColor: AppColors.primaryExtraLight,
                          onSelected: (_) {
                            setState(() {
                              _slotMinutes = mins;
                              _syncTokenCountField();
                            });
                          },
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryExtraLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.confirmation_number_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${_calculateDayTokens(_activeDay)} tokens will be created for $_activeDay',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 68,
                        child: TextField(
                          controller: _tokensOverrideC,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          decoration: InputDecoration(
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Reserved Walk-in Tokens',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _walkinReserve > 0
                          ? () => setState(() => _walkinReserve -= 1)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '$_walkinReserve',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _walkinReserve += 1),
                      icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Advance Booking Allowed',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [1, 2, 3, 7].map((days) {
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Center(
                            child: Text(days == 1 ? '1 day' : '$days days'),
                          ),
                          selected: _advanceDays == days,
                          selectedColor: AppColors.primaryExtraLight,
                          onSelected: (_) => setState(() => _advanceDays = days),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        Obx(
          () => CustomButton(
            label: docName != null
                ? 'Save Schedule & Finish Setup'
                : 'Finish Setup & Go to Dashboard',
            isLoading: _vm.isPortalLoading.value,
            onPressed: _saveStep4AndFinish,
            icon: Icons.check_circle_outline_rounded,
          ),
        ),
      ],
    );
  }
}

class _ShiftDraft {
  TimeOfDay start;
  TimeOfDay end;

  _ShiftDraft({
    this.start = const TimeOfDay(hour: 9, minute: 0),
    this.end = const TimeOfDay(hour: 13, minute: 0),
  });
}

class _TimeButton extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _TimeButton({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F6F9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE7EDF3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.access_time_rounded, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
