import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../models/doctor_model.dart';
import '../../../utils/app_colors.dart';
import '../../../viewmodels/manager_viewmodel.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_text_field.dart';
import 'department_picker_sheet.dart';

/// Balanced 2-Part Add/Edit Doctor Flow with docked bottom navigation bar:
/// - Part 1 of 2: Identity (Photo, Name, Gender) + Specialty & Fee (Department, Fee, Qualification)
/// - Part 2 of 2: Schedule (Days, Shift 1/2, Time/patient, Live Tokens) + Optional PMDC/About
/// Always fills its parent cleanly without dead empty space under buttons.
class DoctorEditorContent extends StatefulWidget {
  final ManagerViewModel vm;
  final DoctorModel? existing;
  final String finishButtonLabel;
  final VoidCallback? onSavedAndDone;
  final VoidCallback? onSavedAndAddAnother;
  final VoidCallback? onBackFromStep1;

  const DoctorEditorContent({
    super.key,
    required this.vm,
    this.existing,
    this.finishButtonLabel = 'Save Doctor',
    this.onSavedAndDone,
    this.onSavedAndAddAnother,
    this.onBackFromStep1,
  });

  @override
  State<DoctorEditorContent> createState() => _DoctorEditorContentState();
}

class _DoctorEditorContentState extends State<DoctorEditorContent> {
  static const List<String> _weekDays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  int _subStep = 1; // 1 = Details, 2 = Timing & Save
  final _step1Key = GlobalKey<FormState>();

  final _nameC = TextEditingController();
  final _feeC = TextEditingController(text: '1500');
  final _qualC = TextEditingController();
  final _specC = TextEditingController();
  final _expC = TextEditingController();
  final _pmdcC = TextEditingController();
  final _aboutC = TextEditingController();

  String _gender = 'Male';
  int? _deptId;
  String _deptName = '';
  bool _showExtraOptional = false;
  bool _saving = false;
  String? _photoBase64;
  Uint8List? _photoBytes;

  // Timing state
  final Set<String> _selectedDays = {'Mon', 'Tue', 'Wed', 'Fri'};
  TimeOfDay _shift1Start = const TimeOfDay(hour: 17, minute: 0);
  TimeOfDay _shift1End = const TimeOfDay(hour: 21, minute: 0);
  bool _hasSecondShift = false;
  TimeOfDay _shift2Start = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _shift2End = const TimeOfDay(hour: 13, minute: 0);
  int _slotMinutes = 10;
  int? _customLoweredTokens;

  @override
  void initState() {
    super.initState();
    _initFromExisting();
  }

  void _initFromExisting() {
    final d = widget.existing;
    if (d != null) {
      _nameC.text = d.name;
      _feeC.text = d.fee > 0 ? d.fee.toString() : '1500';
      _specC.text = d.specialization;
      _qualC.text = d.qualification;
      _expC.text = d.experienceYears?.toString() ?? '';
      _pmdcC.text = d.pmdcNumber;
      _aboutC.text = d.about;
      _gender = d.gender == 'Female' ? 'Female' : 'Male';
      _deptId = d.departmentId;
      _deptName = d.departmentName;
      _slotMinutes = d.avgConsultMinutes > 0 ? d.avgConsultMinutes : 10;
      if (d.scheduleDays.isNotEmpty) {
        _selectedDays
          ..clear()
          ..addAll(d.scheduleDays.map(_shortDay));
      }
      if (d.photoBase64.isNotEmpty) {
        _photoBase64 = d.photoBase64;
        try {
          final clean = _photoBase64!.contains(',')
              ? _photoBase64!.split(',').last
              : _photoBase64!;
          _photoBytes = base64Decode(clean);
        } catch (_) {}
      }
      _loadExistingShifts(d.id);
    }
  }

  Future<void> _loadExistingShifts(int doctorId) async {
    final shifts = await widget.vm.loadDoctorSchedules(doctorId);
    if (!mounted || shifts.isEmpty) return;
    setState(() {
      _selectedDays
        ..clear()
        ..addAll(shifts.map((s) => _shortDay(s.dayOfWeek)));
      _slotMinutes = shifts.first.slotMinutes;
      final s1 = shifts.firstWhereOrNull((s) => s.shiftIndex == 1) ?? shifts.first;
      _shift1Start = _parseTime(s1.startTime, _shift1Start);
      _shift1End = _parseTime(s1.endTime, _shift1End);
      final s2 = shifts.firstWhereOrNull((s) => s.shiftIndex == 2);
      if (s2 != null) {
        _hasSecondShift = true;
        _shift2Start = _parseTime(s2.startTime, _shift2Start);
        _shift2End = _parseTime(s2.endTime, _shift2End);
      }
    });
  }

  String _shortDay(String raw) {
    final t = raw.trim().toLowerCase();
    return _weekDays.firstWhere(
      (d) => t.startsWith(d.toLowerCase()),
      orElse: () => 'Mon',
    );
  }

  TimeOfDay _parseTime(String raw, TimeOfDay fallback) {
    final parts = raw.split(':');
    if (parts.length < 2) return fallback;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1].replaceAll(RegExp(r'[^0-9]'), ''));
    if (h == null || m == null) return fallback;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  @override
  void dispose() {
    _nameC.dispose();
    _feeC.dispose();
    _qualC.dispose();
    _specC.dispose();
    _expC.dispose();
    _pmdcC.dispose();
    _aboutC.dispose();
    super.dispose();
  }

  String _fmt12(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  String _fmt24(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  int _shiftMinutes(TimeOfDay a, TimeOfDay b) {
    final diff = (b.hour * 60 + b.minute) - (a.hour * 60 + a.minute);
    return diff > 0 ? diff : 0;
  }

  int get _totalWorkingMinutes =>
      _shiftMinutes(_shift1Start, _shift1End) +
      (_hasSecondShift ? _shiftMinutes(_shift2Start, _shift2End) : 0);

  int get _calculatedTokens =>
      _slotMinutes <= 0 ? 0 : (_totalWorkingMinutes ~/ _slotMinutes);

  int get _effectiveTokens => _customLoweredTokens ?? _calculatedTokens;

  Future<void> _pickDepartment() async {
    final picked = await DepartmentPickerSheet.show(
      context,
      vm: widget.vm,
      selectedDepartmentId: _deptId,
    );
    if (picked != null && mounted) {
      setState(() {
        _deptId = int.tryParse(picked.departmentId);
        _deptName = picked.name;
      });
    }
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
        Get.snackbar('Image too large', 'Choose an image smaller than 2 MB.');
        return;
      }
      setState(() {
        _photoBytes = bytes;
        _photoBase64 = 'data:image/png;base64,${base64Encode(bytes)}';
      });
    } catch (_) {}
  }

  Future<void> _showLowerTokensDialog() async {
    final maxCalc = _calculatedTokens;
    final ctrl = TextEditingController(text: _effectiveTokens.toString());
    final res = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Adjust Daily Tokens'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Time allows up to $maxCalc tokens/day. Enter a lower cap if needed:',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF3F6F9),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final n = int.tryParse(ctrl.text.trim());
              if (n != null && n > 0) Navigator.pop(ctx, n);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Apply', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (res != null && mounted) {
      setState(() => _customLoweredTokens = res);
    }
    ctrl.dispose();
  }

  void _nextToTiming() {
    if (!_step1Key.currentState!.validate()) return;
    if (_deptId == null) {
      Get.snackbar(
        'Department required',
        'Tap Department to choose from the list.',
        backgroundColor: Colors.orange.shade50,
        colorText: Colors.orange.shade900,
      );
      return;
    }
    setState(() => _subStep = 2);
  }

  Future<void> _submit({required bool addAnother}) async {
    if (_selectedDays.isEmpty) {
      Get.snackbar(
        'Select working days',
        'Tap at least one day (Mon–Sun).',
        backgroundColor: Colors.orange.shade50,
        colorText: Colors.orange.shade900,
      );
      return;
    }
    if (_shiftMinutes(_shift1Start, _shift1End) <= 0 ||
        (_hasSecondShift && _shiftMinutes(_shift2Start, _shift2End) <= 0)) {
      Get.snackbar(
        'Check shift timings',
        'End time must be after start time.',
        backgroundColor: Colors.red.shade50,
        colorText: Colors.red.shade900,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final exp = int.tryParse(_expC.text.trim());
      final payload = <String, dynamic>{
        'name': _nameC.text.trim(),
        'gender': _gender,
        'department_id': _deptId,
        'specialization': _specC.text.trim().isNotEmpty
            ? _specC.text.trim()
            : _deptName,
        'fee': int.tryParse(_feeC.text.trim()) ?? 0,
        'qualification': _qualC.text.trim(),
        if (exp != null) 'experience_years': exp,
        'pmdc_number': _pmdcC.text.trim(),
        'about': _aboutC.text.trim(),
        if (_photoBase64 != null) 'photo_base64': _photoBase64,
      };

      final savedDoc = widget.existing == null
          ? await widget.vm.createDoctor(payload)
          : await widget.vm.updateDoctor(widget.existing!.id, payload);

      if (savedDoc == null) return;

      final walkin = widget.vm.defaultWalkinTokens.value;
      final advance = widget.vm.defaultAdvanceBookingDays.value;
      final totalTokensPerDay = _effectiveTokens > 0 ? _effectiveTokens : 1;
      final shift1Tokens = _hasSecondShift
          ? (_shiftMinutes(_shift1Start, _shift1End) ~/ _slotMinutes)
              .clamp(1, 200)
          : totalTokensPerDay;
      final shift2Tokens = _hasSecondShift
          ? (_shiftMinutes(_shift2Start, _shift2End) ~/ _slotMinutes)
              .clamp(1, 200)
          : 0;

      final shiftsPayload = <Map<String, dynamic>>[];
      for (final day in _selectedDays) {
        shiftsPayload.add({
          'day_of_week': day,
          'shift_index': 1,
          'start_time': _fmt24(_shift1Start),
          'end_time': _fmt24(_shift1End),
          'slot_minutes': _slotMinutes,
          'total_tokens': shift1Tokens,
          'walkin_reserve': walkin,
          'advance_booking_days': advance,
        });
        if (_hasSecondShift) {
          shiftsPayload.add({
            'day_of_week': day,
            'shift_index': 2,
            'start_time': _fmt24(_shift2Start),
            'end_time': _fmt24(_shift2End),
            'slot_minutes': _slotMinutes,
            'total_tokens': shift2Tokens,
            'walkin_reserve': 0,
            'advance_booking_days': advance,
          });
        }
      }

      await widget.vm.saveDoctorSchedules(savedDoc.id, shiftsPayload);
      if (!mounted) return;

      if (addAnother) {
        _resetForNextDoctor();
        widget.onSavedAndAddAnother?.call();
      } else {
        widget.onSavedAndDone?.call();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _resetForNextDoctor() {
    setState(() {
      _subStep = 1;
      _nameC.clear();
      _feeC.text = '1500';
      _qualC.clear();
      _specC.clear();
      _expC.clear();
      _pmdcC.clear();
      _aboutC.clear();
      _deptId = null;
      _deptName = '';
      _photoBase64 = null;
      _photoBytes = null;
      _customLoweredTokens = null;
      _hasSecondShift = false;
      _showExtraOptional = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: List.generate(2, (idx) {
                  final active = idx + 1 <= _subStep;
                  return Expanded(
                    child: Container(
                      height: 6,
                      margin: EdgeInsets.only(right: idx == 0 ? 6 : 0),
                      decoration: BoxDecoration(
                        color:
                            active ? AppColors.primary : const Color(0xFFE1E8EE),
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
                    _subStep == 1
                        ? '1. Doctor Details & Fee'
                        : '2. Schedule & Save',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  Text(
                    'Part $_subStep of 2',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
            child: _subStep == 1 ? _buildPart1Details() : _buildPart2Timing(),
          ),
        ),
        _buildDockedFooter(),
      ],
    );
  }

  Widget _buildDockedFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: _subStep == 1
            ? Row(
                children: [
                  if (widget.onBackFromStep1 != null) ...[
                    SizedBox(
                      height: 52,
                      child: OutlinedButton(
                        onPressed: widget.onBackFromStep1,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                        ),
                        child: const Text('Back'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: CustomButton(
                      label: 'Next: Days & Timing',
                      onPressed: _nextToTiming,
                      icon: Icons.arrow_forward_rounded,
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          onPressed:
                              _saving ? null : () => setState(() => _subStep = 1),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                          ),
                          child: const Text('Back'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CustomButton(
                          label: widget.existing != null
                              ? 'Save Changes'
                              : widget.finishButtonLabel,
                          isLoading: _saving,
                          onPressed: () => _submit(addAnother: false),
                          icon: Icons.check_rounded,
                        ),
                      ),
                    ],
                  ),
                  if (widget.existing == null) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton(
                        onPressed:
                            _saving ? null : () => _submit(addAnother: true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          side: const BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Save & Add Another Doctor',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  // ---------------- PART 1 OF 2: DOCTOR DETAILS + FEE ----------------
  Widget _buildPart1Details() {
    return Form(
      key: _step1Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: _pickPhoto,
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.primaryExtraLight,
                        backgroundImage: _photoBytes != null
                            ? MemoryImage(_photoBytes!)
                            : null,
                        child: _photoBytes == null
                            ? const Icon(
                                Icons.add_a_photo_rounded,
                                color: AppColors.primary,
                                size: 22,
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
                            'Doctor Identity',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Tap circle to upload photo (optional)',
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
                  controller: _nameC,
                  label: 'Doctor name',
                  hint: 'e.g., Dr. Sara Malik',
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Doctor name is required'
                      : null,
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
                  children: ['Male', 'Female'].map((g) {
                    final selected = _gender == g;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: g == 'Male' ? 10 : 0),
                        child: InkWell(
                          onTap: () => setState(() => _gender = g),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.primaryExtraLight
                                  : const Color(0xFFF3F6F9),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primary
                                    : const Color(0xFFE7EDF3),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                g,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? AppColors.primaryDark
                                      : AppColors.textPrimary,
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

          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Department',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: _pickDepartment,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 15,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F6F9),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _deptId != null
                            ? AppColors.primary
                            : const Color(0xFFE7EDF3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _deptName.isNotEmpty
                                ? _deptName
                                : 'Tap to search or choose department',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: _deptName.isNotEmpty
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: _deptName.isNotEmpty
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: _feeC,
                        label: 'Fee (Rs)',
                        hint: '2000',
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim()) ?? 0;
                          return n <= 0 ? 'Required' : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CustomTextField(
                        controller: _qualC,
                        label: 'Qualification',
                        hint: 'MBBS, FCPS',
                        textInputAction: TextInputAction.done,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- PART 2 OF 2: TIMING + OPTIONAL ----------------
  Widget _buildPart2Timing() {
    final hours = (_totalWorkingMinutes / 60).toStringAsFixed(
      _totalWorkingMinutes % 60 == 0 ? 0 : 1,
    );
    final walkin = widget.vm.defaultWalkinTokens.value;
    final online = (_effectiveTokens - walkin).clamp(0, _effectiveTokens);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Working Days',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _weekDays.map((day) {
                  final on = _selectedDays.contains(day);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (on) {
                          _selectedDays.remove(day);
                        } else {
                          _selectedDays.add(day);
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: on ? AppColors.primary : const Color(0xFFF3F6F9),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text(
                        day,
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
              _ShiftTimeRow(
                title: 'Shift 1',
                start: _fmt12(_shift1Start),
                end: _fmt12(_shift1End),
                onPickStart: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: _shift1Start,
                  );
                  if (t != null) {
                    setState(() {
                      _shift1Start = t;
                      _customLoweredTokens = null;
                    });
                  }
                },
                onPickEnd: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: _shift1End,
                  );
                  if (t != null) {
                    setState(() {
                      _shift1End = t;
                      _customLoweredTokens = null;
                    });
                  }
                },
              ),
              if (_hasSecondShift) ...[
                const SizedBox(height: 12),
                _ShiftTimeRow(
                  title: 'Shift 2',
                  start: _fmt12(_shift2Start),
                  end: _fmt12(_shift2End),
                  onRemove: () => setState(() {
                    _hasSecondShift = false;
                    _customLoweredTokens = null;
                  }),
                  onPickStart: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: _shift2Start,
                    );
                    if (t != null) {
                      setState(() {
                        _shift2Start = t;
                        _customLoweredTokens = null;
                      });
                    }
                  },
                  onPickEnd: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: _shift2End,
                    );
                    if (t != null) {
                      setState(() {
                        _shift2End = t;
                        _customLoweredTokens = null;
                      });
                    }
                  },
                ),
              ] else
                TextButton(
                  onPressed: () => setState(() => _hasSecondShift = true),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  child: const Text(
                    '+ Add second shift',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              const SizedBox(height: 10),
              const Text(
                'Time per patient',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [5, 10, 15, 20].map((m) {
                  final on = _slotMinutes == m;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: m == 20 ? 0 : 8),
                      child: InkWell(
                        onTap: () => setState(() {
                          _slotMinutes = m;
                          _customLoweredTokens = null;
                        }),
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: on
                                ? AppColors.primary
                                : const Color(0xFFF3F6F9),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Center(
                            child: Text(
                              '$m min',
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
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF7EF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFC2E7D0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$_effectiveTokens tokens per day',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0E6B47),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: _showLowerTokensDialog,
                          child: const Text(
                            'Lower number',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0E6B47),
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$hours hrs at $_slotMinutes min = $_calculatedTokens · $online online, $walkin walk-in',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF1F7A57),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              InkWell(
                onTap: () =>
                    setState(() => _showExtraOptional = !_showExtraOptional),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'More optional details (PMDC, Experience, About)',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      _showExtraOptional ? Icons.remove : Icons.add,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ],
                ),
              ),
              if (_showExtraOptional) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: _expC,
                        label: 'Experience (Yrs)',
                        hint: '8',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CustomTextField(
                        controller: _pmdcC,
                        label: 'PMDC No.',
                        hint: '12345-S',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                CustomTextField(
                  controller: _specC,
                  label: 'Sub-specialty',
                  hint: 'e.g., Interventional Cardiologist',
                ),
                const SizedBox(height: 10),
                CustomTextField(
                  controller: _aboutC,
                  label: 'About Doctor',
                  hint: 'Short bio for patients',
                  textInputAction: TextInputAction.done,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ShiftTimeRow extends StatelessWidget {
  final String title;
  final String start;
  final String end;
  final VoidCallback onPickStart;
  final VoidCallback onPickEnd;
  final VoidCallback? onRemove;

  const _ShiftTimeRow({
    required this.title,
    required this.start,
    required this.end,
    required this.onPickStart,
    required this.onPickEnd,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            if (onRemove != null)
              GestureDetector(
                onTap: onRemove,
                child: const Text(
                  'Remove',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _BoxTimePicker(
                label: 'Start time',
                value: start,
                onTap: onPickStart,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BoxTimePicker(
                label: 'End time',
                value: end,
                onTap: onPickEnd,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BoxTimePicker extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _BoxTimePicker({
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F6F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE7EDF3)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.access_time_rounded,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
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
