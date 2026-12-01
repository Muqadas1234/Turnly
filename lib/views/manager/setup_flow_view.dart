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

/// Compact Multi-Step Post-Approval Setup Flow (no long scrolling):
/// Page 1 of 4: Hospital Basic Info (Logo, Name, Address, City)
/// Page 2 of 4: Contact & OPD Timings (Phone, Emergency no., Opens/Closes)
/// Page 3 of 4: Facilities & Booking Rules (Facilities, Walk-in tokens, Advance booking)
/// Page 4 of 4: Add Doctor (3 compact sub-steps; Doctors list lives separately on Dashboard -> Doctors)
class SetupFlowView extends StatefulWidget {
  const SetupFlowView({super.key});

  @override
  State<SetupFlowView> createState() => _SetupFlowViewState();
}

class _SetupFlowViewState extends State<SetupFlowView> {
  ManagerViewModel get _vm => Get.isRegistered<ManagerViewModel>()
      ? Get.find<ManagerViewModel>()
      : Get.put(ManagerViewModel(), permanent: true);

  int _page = 1; // 1..4

  final _page1Key = GlobalKey<FormState>();
  final _page2Key = GlobalKey<FormState>();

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

  Future<void> _saveHospitalInfoAndGoToDoctor() async {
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
      setState(() => _page = 4);
    }
  }

  Future<void> _finishSetup() async {
    await _vm.completeSetupWizard();
    Get.offAllNamed(AppRoutes.managerDashboard);
  }

  @override
  Widget build(BuildContext context) {
    const titles = [
      'Hospital Details',
      'Contact & OPD Hours',
      'Facilities & Rules',
      'Add Doctor',
    ];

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
                    if (_page > 1)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: TurnlyBackButton(
                          dark: true,
                          onTap: () => setState(() => _page -= 1),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Step $_page of 4',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white70,
                            ),
                          ),
                          Text(
                            titles[_page - 1],
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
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
                    value: _page / 4,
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
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: _buildCurrentPage(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentPage() {
    switch (_page) {
      case 1:
        return _buildPage1BasicInfo();
      case 2:
        return _buildPage2ContactAndHours();
      case 3:
        return _buildPage3FacilitiesAndRules();
      default:
        return DoctorEditorContent(
          vm: _vm,
          finishButtonLabel: 'Save & Finish Setup',
          onBackFromStep1: () => setState(() => _page = 3),
          onSavedAndDone: _finishSetup,
          onSavedAndAddAnother: () {
            Get.snackbar(
              'Doctor saved',
              'Enter next doctor details below.',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.green.shade50,
              colorText: Colors.green.shade900,
            );
          },
        );
    }
  }

  // ---------------- PAGE 1: LOGO, NAME, ADDRESS, CITY ----------------
  Widget _buildPage1BasicInfo() {
    return Form(
      key: _page1Key,
      child: Column(
        children: [
          TurnlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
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
                    Flexible(
                      child: OutlinedButton(
                        onPressed: _pickLogo,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          _logoName ?? 'Upload logo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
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
                  textInputAction: TextInputAction.done,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          CustomButton(
            label: 'Next: Contact & Hours',
            onPressed: () {
              if (_page1Key.currentState!.validate()) {
                setState(() => _page = 2);
              }
            },
            icon: Icons.arrow_forward_rounded,
          ),
        ],
      ),
    );
  }

  // ---------------- PAGE 2: PHONE, EMERGENCY, OPD TIMING ----------------
  Widget _buildPage2ContactAndHours() {
    return Form(
      key: _page2Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TurnlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomTextField(
                  controller: _phoneC,
                  label: 'Reception Phone',
                  hint: '021-3456789',
                  keyboardType: TextInputType.phone,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: _emergencyC,
                  label: 'Emergency Number (Optional)',
                  hint: '021-3456700',
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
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
          const SizedBox(height: 20),
          Row(
            children: [
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: () => setState(() => _page = 1),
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
                  label: 'Next: Facilities & Rules',
                  onPressed: () {
                    if (_page2Key.currentState!.validate()) {
                      setState(() => _page = 3);
                    }
                  },
                  icon: Icons.arrow_forward_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------- PAGE 3: FACILITIES & BOOKING RULES ----------------
  Widget _buildPage3FacilitiesAndRules() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 5),
              const Text(
                'Kept aside for patients who come to the hospital',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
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
        const SizedBox(height: 20),
        Obx(() {
          final saving = _vm.isPortalLoading.value;
          return Row(
            children: [
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: saving ? null : () => setState(() => _page = 2),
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
                  onPressed: _saveHospitalInfoAndGoToDoctor,
                  icon: Icons.arrow_forward_rounded,
                ),
              ),
            ],
          );
        }),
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
