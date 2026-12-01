import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/mobile_ui.dart';
import 'widgets/doctor_editor_sheet.dart';

/// Balanced 3-Step Manager Setup Flow with docked bottom navigation bars (zero empty gap, uncongested cards):
/// Step 1 of 3: Hospital & Contact Info
/// Step 2 of 3: OPD Hours, Facilities & Booking Rules
/// Step 3 of 3: Add Doctor (2 compact parts)
class SetupFlowView extends StatefulWidget {
  const SetupFlowView({super.key});

  @override
  State<SetupFlowView> createState() => _SetupFlowViewState();
}

class _SetupFlowViewState extends State<SetupFlowView> {
  ManagerViewModel get _vm => Get.isRegistered<ManagerViewModel>()
      ? Get.find<ManagerViewModel>()
      : Get.put(ManagerViewModel(), permanent: true);

  int _step = 1; // 1..3

  final _step1Key = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _addressC = TextEditingController();
  final _cityC = TextEditingController();
  final _phoneC = TextEditingController();
  final _emergencyC = TextEditingController();

  TimeOfDay _opens = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _closes = const TimeOfDay(hour: 22, minute: 0);
  int _walkinTokens = 4;
  int _advanceDays = 3;
  final Set<String> _facilities = {'Emergency', 'Pharmacy', 'Lab'};
  String? _logoBase64;
  String? _logoName;
  Uint8List? _logoBytes;

  static const List<(String, IconData)> _facilityOptions = [
    ('Emergency', Icons.emergency_outlined),
    ('Pharmacy', Icons.local_pharmacy_outlined),
    ('Lab', Icons.biotech_outlined),
    ('Parking', Icons.local_parking_outlined),
    ('Ambulance', Icons.airport_shuttle_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _prefillHospital();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _vm.loadMasterDepartments();
      _vm.loadDepartments();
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

  Future<void> _saveHospitalAndGoToDoctor() async {
    _vm.defaultWalkinTokens.value = _walkinTokens;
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
      setState(() => _step = 3);
    }
  }

  Future<void> _finishSetup() async {
    await _vm.completeSetupWizard();
    Get.offAllNamed(AppRoutes.managerDashboard);
  }

  @override
  Widget build(BuildContext context) {
    const titles = [
      'Hospital & Contact Info',
      'OPD Timing & Rules',
      'Add Doctor',
    ];
    const subtitles = [
      'Basic details patients see on your hospital profile',
      'Set daily opening hours, facilities & booking rules',
      'Add doctor details, fee & available timing',
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 28,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (_step > 1)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: TurnlyBackButton(
                          dark: true,
                          onTap: () => setState(() => _step -= 1),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Step $_step of 3',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            titles[_step - 1],
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitles[_step - 1],
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _finishSetup,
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
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _step / 3,
                    minHeight: 6,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ],
            ),
          ),

          if (_step == 3)
            Expanded(
              child: DoctorEditorContent(
                vm: _vm,
                finishButtonLabel: 'Save & Finish Setup',
                onBackFromStep1: () => setState(() => _step = 2),
                onSavedAndDone: _finishSetup,
                onSavedAndAddAnother: () {
                  Get.snackbar(
                    'Doctor added',
                    'Enter details for the next doctor.',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: Colors.green.shade50,
                    colorText: Colors.green.shade900,
                  );
                },
              ),
            )
          else ...[
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                child: _step == 1
                    ? _buildStep1HospitalAndContact()
                    : _buildStep2TimingsAndRules(),
              ),
            ),
            _buildDockedStepFooter(),
          ],
        ],
      ),
    );
  }

  Widget _buildDockedStepFooter() {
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
        child: _step == 1
            ? CustomButton(
                label: 'Next: OPD Timing & Rules',
                onPressed: () {
                  if (_step1Key.currentState!.validate()) {
                    setState(() => _step = 2);
                  }
                },
                icon: Icons.arrow_forward_rounded,
              )
            : Obx(() {
                final saving = _vm.isPortalLoading.value;
                return Row(
                  children: [
                    SizedBox(
                      height: 52,
                      child: OutlinedButton(
                        onPressed:
                            saving ? null : () => setState(() => _step = 1),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                        ),
                        child: const Text('Back'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CustomButton(
                        label: 'Next: Add Doctor',
                        isLoading: saving,
                        onPressed: _saveHospitalAndGoToDoctor,
                        icon: Icons.arrow_forward_rounded,
                      ),
                    ),
                  ],
                );
              }),
      ),
    );
  }

  // ---------------- STEP 1 OF 3: HOSPITAL INFO + CONTACT ----------------
  Widget _buildStep1HospitalAndContact() {
    return Form(
      key: _step1Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TurnlyCard(
            padding: const EdgeInsets.all(18),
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
                    const SizedBox(width: 14),
                    Flexible(
                      child: OutlinedButton.icon(
                        onPressed: _pickLogo,
                        icon: const Icon(Icons.upload_rounded, size: 18),
                        label: Text(
                          _logoName ?? 'Upload logo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _nameC,
                  label: 'Hospital name',
                  hint: 'Shifa Care Hospital',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _addressC,
                  label: 'Address',
                  hint: 'Main Shahrah-e-Faisal',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _cityC,
                  label: 'City',
                  hint: 'Karachi',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TurnlyCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: _phoneC,
                    label: 'Reception Phone',
                    hint: '021-3456789',
                    keyboardType: TextInputType.phone,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomTextField(
                    controller: _emergencyC,
                    label: 'Emergency No.',
                    hint: '021-3456700',
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- STEP 2 OF 3: SPACIOUS OPD TIMING, FACILITIES & BOOKING RULES ----------------
  Widget _buildStep2TimingsAndRules() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Card 1: OPD Timing + Facilities (spacious, uncongested)
        TurnlyCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 18, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text(
                    'Daily OPD Hours',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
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
              const SizedBox(height: 20),
              const Text(
                'Hospital Facilities',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _facilityOptions.map((item) {
                  final name = item.$1;
                  final icon = item.$2;
                  final on = _facilities.contains(name);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (on) {
                          _facilities.remove(name);
                        } else {
                          _facilities.add(name);
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: on
                            ? AppColors.primaryExtraLight
                            : const Color(0xFFF3F6F9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: on ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 16,
                            color: on
                                ? AppColors.primaryDark
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            name,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: on
                                  ? AppColors.primaryDark
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Card 2: Booking Rules (Visual stepper + spacious advance booking selector)
        TurnlyCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.rule_folder_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Token Booking Rules',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Walk-in Tokens / Day',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Kept aside per doctor for walk-ins',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F6F9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: _walkinTokens > 0
                              ? () => setState(() => _walkinTokens -= 1)
                              : null,
                          icon: const Icon(Icons.remove_rounded, size: 18),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            '$_walkinTokens',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() => _walkinTokens += 1),
                          icon: const Icon(
                            Icons.add_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 28),
              const Text(
                'Patients can book ahead',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [1, 2, 3, 7].map((d) {
                  final on = _advanceDays == d;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: d == 7 ? 0 : 8),
                      child: InkWell(
                        onTap: () => setState(() => _advanceDays = d),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: on
                                ? AppColors.primary
                                : const Color(0xFFF3F6F9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              d == 1 ? '1 day' : '$d days',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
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
      ],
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
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F6F9),
          borderRadius: BorderRadius.circular(14),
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
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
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
          ],
        ),
      ),
    );
  }
}
