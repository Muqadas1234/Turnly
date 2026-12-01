import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../services/api_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/mobile_ui.dart';

/// Step 9: Manager Settings Screen.
/// Hospital profile edit, booking ON/OFF, cancel rule, payment mode, language,
/// change password, and logout.
class ManagerSettingsView extends StatefulWidget {
  final bool embedded;

  const ManagerSettingsView({super.key, this.embedded = false});

  @override
  State<ManagerSettingsView> createState() => _ManagerSettingsViewState();
}

class _ManagerSettingsViewState extends State<ManagerSettingsView> {
  ManagerViewModel get _vm => Get.isRegistered<ManagerViewModel>()
      ? Get.find<ManagerViewModel>()
      : Get.put(ManagerViewModel(), permanent: true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _vm.loadMyHospital(routeByStatus: false);
      _vm.loadTokenSettings();
    });
  }

  void _goBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Get.offAllNamed(AppRoutes.managerDashboard);
    }
  }

  Future<void> _updateSetting(Map<String, dynamic> patch) async {
    final current = _vm.tokenSettings.value.toMap();
    await _vm.updateTokenSettings({...current, ...patch});
  }

  Future<void> _openEditHospitalProfile() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditHospitalProfileSheet(vm: _vm),
    );
  }

  Future<void> _openChangePasswordDialog() async {
    final currentC = TextEditingController();
    final newC = TextEditingController();
    final confirmC = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var submitting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Change Password'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                  controller: currentC,
                  label: 'Current Password',
                  obscureText: true,
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Enter current password' : null,
                ),
                const SizedBox(height: 10),
                CustomTextField(
                  controller: newC,
                  label: 'New Password',
                  obscureText: true,
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'Minimum 6 characters' : null,
                ),
                const SizedBox(height: 10),
                CustomTextField(
                  controller: confirmC,
                  label: 'Confirm Password',
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) =>
                      v != newC.text ? 'Passwords do not match' : null,
                ),
              ],
            ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setModalState(() => submitting = true);
                      try {
                        final res = await ApiService.changePassword(
                          currentPassword: currentC.text,
                          newPassword: newC.text,
                        );
                        if (!ctx.mounted) return;
                        if (res['success'] == true) {
                          Navigator.pop(ctx);
                          Get.snackbar(
                            'Password changed',
                            'Your password has been updated.',
                            backgroundColor: Colors.green.shade50,
                            colorText: Colors.green.shade900,
                          );
                        } else {
                          Get.snackbar(
                            'Error',
                            (res['message'] ?? 'Could not change password.')
                                .toString(),
                            backgroundColor: Colors.red.shade50,
                            colorText: Colors.red.shade900,
                          );
                        }
                      } catch (_) {
                        Get.snackbar(
                          'Network error',
                          'Check your internet connection.',
                        );
                      } finally {
                        if (ctx.mounted) setModalState(() => submitting = false);
                      }
                    },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              child: Text(
                submitting ? 'Saving...' : 'Update',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );

    currentC.dispose();
    newC.dispose();
    confirmC.dispose();
  }

  Future<void> _confirmLogout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Logout?'),
        content: const Text(
          'Are you sure you want to sign out of your hospital manager account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (yes == true) {
      if (Get.isRegistered<AuthViewModel>()) {
        await Get.find<AuthViewModel>().logout();
      } else {
        _vm.resetSession();
        await ApiService.clearAll();
        Get.offAllNamed(AppRoutes.login);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = Column(
      children: [
        TurnlyHeroHeader(
          bottomRadius: 28,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 26),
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
                      'Settings',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Hospital profile, booking rules & account',
                      style: TextStyle(fontSize: 12.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Obx(() {
              final hosp = _vm.currentHospital.value;
              final settings = _vm.tokenSettings.value;
              final busy = _vm.isPortalLoading.value;
              assert(busy == true || busy == false);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'HOSPITAL',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TurnlyCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.primaryExtraLight,
                            child: Icon(
                              Icons.local_hospital_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          title: Text(
                            hosp?.name.isNotEmpty == true
                                ? hosp!.name
                                : 'Edit Hospital Profile',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            hosp != null
                                ? '${hosp.city} • ${hosp.opdTimings}'
                                : 'Update name, address, timings & facilities',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: _openEditHospitalProfile,
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.primaryExtraLight,
                            child: Icon(
                              Icons.auto_fix_high_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          title: const Text(
                            'Hospital & Doctors Setup Guide',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: const Text(
                            'Open 2-step quick setup flow',
                            style: TextStyle(fontSize: 12.5),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Get.toNamed(AppRoutes.setupWizard),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'BOOKING & TOKEN RULES',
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
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: AppColors.primary,
                          title: const Text(
                            'Accept Patient Token Bookings',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            settings.bookingEnabled
                                ? 'Patients can book tokens online'
                                : 'Bookings are currently PAUSED',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: settings.bookingEnabled
                                  ? AppColors.textSecondary
                                  : AppColors.error,
                            ),
                          ),
                          value: settings.bookingEnabled,
                          onChanged: (v) =>
                              _updateSetting({'booking_enabled': v}),
                        ),
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: AppColors.primary,
                          title: const Text(
                            'Allow Patient Cancellation',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: const Text(
                            'Patients can cancel booked tokens before visit',
                            style: TextStyle(fontSize: 12.5),
                          ),
                          value: settings.allowPatientCancel,
                          onChanged: (v) =>
                              _updateSetting({'allow_patient_cancel': v}),
                        ),
                        if (settings.allowPatientCancel) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Cancel Before Appointment',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              (30, '30 min'),
                              (60, '1 hour'),
                              (120, '2 hours'),
                              (1440, '24 hours'),
                            ].map((opt) {
                              final selected =
                                  settings.cancelCutoffMinutes == opt.$1;
                              return ChoiceChip(
                                label: Text(opt.$2),
                                selected: selected,
                                selectedColor: AppColors.primaryExtraLight,
                                onSelected: (_) => _updateSetting(
                                  {'cancel_cutoff_minutes': opt.$1},
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                        const Divider(height: 24),
                        const Text(
                          'Payment Method',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: ChoiceChip(
                                label: const Center(
                                  child: Text('Pay at Hospital'),
                                ),
                                selected:
                                    settings.paymentMode == 'pay_at_hospital',
                                selectedColor: AppColors.primaryExtraLight,
                                onSelected: (_) => _updateSetting(
                                  {'payment_mode': 'pay_at_hospital'},
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ChoiceChip(
                                label: const Center(child: Text('Online')),
                                selected: settings.paymentMode == 'online',
                                selectedColor: AppColors.primaryExtraLight,
                                onSelected: (_) =>
                                    _updateSetting({'payment_mode': 'online'}),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Language',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: ChoiceChip(
                                label: const Center(child: Text('English')),
                                selected: settings.language == 'en',
                                selectedColor: AppColors.primaryExtraLight,
                                onSelected: (_) =>
                                    _updateSetting({'language': 'en'}),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ChoiceChip(
                                label: const Center(child: Text('اردو (Urdu)')),
                                selected: settings.language == 'ur',
                                selectedColor: AppColors.primaryExtraLight,
                                onSelected: (_) =>
                                    _updateSetting({'language': 'ur'}),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'ACCOUNT',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TurnlyCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.primaryExtraLight,
                            child: Icon(
                              Icons.lock_outline_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          title: const Text(
                            'Change Password',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: _openChangePasswordDialog,
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.red.shade50,
                            child: const Icon(
                              Icons.logout_rounded,
                              color: AppColors.error,
                            ),
                          ),
                          title: const Text(
                            'Logout',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.error,
                            ),
                          ),
                          onTap: _confirmLogout,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: body,
    );
  }
}

class _EditHospitalProfileSheet extends StatefulWidget {
  final ManagerViewModel vm;

  const _EditHospitalProfileSheet({required this.vm});

  @override
  State<_EditHospitalProfileSheet> createState() =>
      _EditHospitalProfileSheetState();
}

class _EditHospitalProfileSheetState extends State<_EditHospitalProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _addressC = TextEditingController();
  final _cityC = TextEditingController();
  final _phoneC = TextEditingController();
  final _emergencyC = TextEditingController();
  final _opdC = TextEditingController();
  final _descC = TextEditingController();

  final Set<String> _facilities = {};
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
    final h = widget.vm.currentHospital.value;
    if (h != null) {
      _nameC.text = h.name;
      _addressC.text = h.address;
      _cityC.text = h.city;
      _phoneC.text = h.phone;
      _emergencyC.text = h.emergencyPhone;
      _opdC.text = h.opdTimings;
      _descC.text = h.description;
      _facilities.addAll(h.facilities);
    }
  }

  @override
  void dispose() {
    _nameC.dispose();
    _addressC.dispose();
    _cityC.dispose();
    _phoneC.dispose();
    _emergencyC.dispose();
    _opdC.dispose();
    _descC.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    try {
      final files = await FilePicker.pickFiles(
        dialogTitle: 'Select Hospital Logo',
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        Get.snackbar('Image too large', 'Please pick a logo under 2 MB.');
        return;
      }
      setState(() {
        _logoBytes = bytes;
        _logoName = files.first.name;
        _logoBase64 = 'data:image/png;base64,${base64Encode(bytes)}';
      });
    } catch (_) {}
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await widget.vm.updateHospitalProfile({
      'name': _nameC.text.trim(),
      'address': _addressC.text.trim(),
      'city': _cityC.text.trim(),
      'phone': _phoneC.text.trim(),
      'emergency_phone': _emergencyC.text.trim(),
      'opd_timings': _opdC.text.trim(),
      'description': _descC.text.trim(),
      'facilities': _facilities.toList(),
      if (_logoBase64 != null) 'logo_base64': _logoBase64,
      if (_logoName != null) 'logo_name': _logoName,
    });
    if (ok && mounted) Navigator.pop(context);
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
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 6),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Edit Hospital Profile',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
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
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _pickLogo,
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: AppColors.primaryExtraLight,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: _logoBytes != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Image.memory(
                                      _logoBytes!,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : const Icon(
                                    Icons.add_a_photo_rounded,
                                    color: AppColors.primary,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          onPressed: _pickLogo,
                          child: Text(_logoName ?? 'Change Logo'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _nameC,
                      label: 'Hospital Name',
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 10),
                    CustomTextField(
                      controller: _addressC,
                      label: 'Address',
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 10),
                    CustomTextField(
                      controller: _cityC,
                      label: 'City',
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            controller: _phoneC,
                            label: 'Phone',
                            keyboardType: TextInputType.phone,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: CustomTextField(
                            controller: _emergencyC,
                            label: 'Emergency No.',
                            keyboardType: TextInputType.phone,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    CustomTextField(
                      controller: _opdC,
                      label: 'OPD Timings',
                      hint: '9:00 AM - 10:00 PM',
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Facilities',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _facilityOptions.map((fac) {
                        final on = _facilities.contains(fac);
                        return FilterChip(
                          selected: on,
                          label: Text(fac),
                          selectedColor: AppColors.primaryExtraLight,
                          onSelected: (v) {
                            setState(() {
                              if (v) {
                                _facilities.add(fac);
                              } else {
                                _facilities.remove(fac);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    CustomTextField(
                      controller: _descC,
                      label: 'Short Description',
                      textInputAction: TextInputAction.done,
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
                    label: 'Save Profile',
                    isLoading: widget.vm.isPortalLoading.value,
                    onPressed: _save,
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
