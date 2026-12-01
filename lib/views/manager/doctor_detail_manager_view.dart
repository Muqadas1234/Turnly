import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/doctor_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';
import 'widgets/doctor_editor_sheet.dart';

/// Full Manager-side Doctor Detail View:
/// Shows every saved detail + shifts/timings for a doctor, with Edit, Status toggle,
/// Mark Leave, and Delete (with confirmation).
class DoctorDetailManagerView extends StatefulWidget {
  final DoctorModel? initialDoctor;

  const DoctorDetailManagerView({super.key, this.initialDoctor});

  @override
  State<DoctorDetailManagerView> createState() =>
      _DoctorDetailManagerViewState();
}

class _DoctorDetailManagerViewState extends State<DoctorDetailManagerView> {
  ManagerViewModel get _vm => Get.isRegistered<ManagerViewModel>()
      ? Get.find<ManagerViewModel>()
      : Get.put(ManagerViewModel(), permanent: true);

  DoctorModel? _doctor;
  List<DoctorScheduleModel> _shifts = [];
  bool _loadingShifts = true;

  @override
  void initState() {
    super.initState();
    final arg = Get.arguments;
    _doctor = widget.initialDoctor ?? (arg is DoctorModel ? arg : null);
    if (_doctor != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _refreshDetail());
    }
  }

  Future<void> _refreshDetail() async {
    final d = _doctor;
    if (d == null) return;
    setState(() => _loadingShifts = true);
    await _vm.loadDoctors();
    final updated = _vm.doctors.firstWhereOrNull((item) => item.id == d.id);
    final loadedShifts = await _vm.loadDoctorSchedules(d.id);
    if (!mounted) return;
    setState(() {
      if (updated != null) _doctor = updated;
      _shifts = loadedShifts;
      _loadingShifts = false;
    });
  }

  Uint8List? _decodePhoto(String raw) {
    if (raw.isEmpty) return null;
    try {
      final clean = raw.contains(',') ? raw.split(',').last : raw;
      return base64Decode(clean);
    } catch (_) {
      return null;
    }
  }

  String _format24To12(String raw) {
    final parts = raw.split(':');
    if (parts.length < 2) return raw;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1].replaceAll(RegExp(r'[^0-9]'), ''));
    if (h == null || m == null) return raw;
    final period = h >= 12 ? 'PM' : 'AM';
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$h12:${m.toString().padLeft(2, '0')} $period';
  }

  Future<void> _openEdit() async {
    final d = _doctor;
    if (d == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.92,
        ),
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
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
                      'Edit Doctor',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: DoctorEditorContent(
                vm: _vm,
                existing: d,
                finishButtonLabel: 'Save Changes',
                onSavedAndDone: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
    await _refreshDetail();
  }

  Future<void> _confirmDelete() async {
    final d = _doctor;
    if (d == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Delete Dr. ${d.name}?'),
        content: const Text(
          'This doctor and their schedule will be permanently removed from your hospital. Are you sure?',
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
    if (confirmed == true) {
      final deleted = await _vm.deleteDoctor(d.id);
      if (deleted && mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  Future<void> _toggleStatus() async {
    final d = _doctor;
    if (d == null) return;
    final ok = await _vm.toggleDoctorLeave(d);
    if (ok) {
      await _refreshDetail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _doctor;
    if (d == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Doctor Details')),
        body: const Center(child: Text('Doctor details unavailable.')),
      );
    }

    final photoBytes = _decodePhoto(d.photoBase64);
    final missingTiming = !d.hasSchedule && _shifts.isEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 28,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
            child: Row(
              children: [
                TurnlyBackButton(
                  dark: true,
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 14),
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  backgroundImage:
                      photoBytes != null ? MemoryImage(photoBytes) : null,
                  child: photoBytes == null
                      ? Text(
                          d.name.isNotEmpty ? d.name[0].toUpperCase() : 'D',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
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
                        d.name.startsWith('Dr.') ? d.name : 'Dr. ${d.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        d.departmentName.isNotEmpty
                            ? d.departmentName
                            : 'Hospital Doctor',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TurnlyStatusPill(
                        label: missingTiming
                            ? 'Timing missing'
                            : (d.isOnLeave ? 'On Leave' : 'Active'),
                        bg: missingTiming || d.isOnLeave
                            ? Colors.amber.shade100
                            : Colors.white.withValues(alpha: 0.22),
                        textColor: missingTiming || d.isOnLeave
                            ? Colors.amber.shade900
                            : Colors.white,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Delete Doctor',
                  onPressed: _confirmDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _refreshDetail,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  TurnlyCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Doctor Information',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _DetailRow(
                          icon: Icons.payments_outlined,
                          label: 'Consultation Fee',
                          value: d.fee > 0 ? 'Rs. ${d.fee}' : 'Not set',
                        ),
                        _DetailRow(
                          icon: Icons.wc_rounded,
                          label: 'Gender',
                          value: d.gender,
                        ),
                        _DetailRow(
                          icon: Icons.school_outlined,
                          label: 'Qualification',
                          value: d.qualification.isNotEmpty
                              ? d.qualification
                              : 'Not provided',
                        ),
                        _DetailRow(
                          icon: Icons.medical_services_outlined,
                          label: 'Specialization',
                          value: d.specialization.isNotEmpty
                              ? d.specialization
                              : d.departmentName,
                        ),
                        _DetailRow(
                          icon: Icons.work_history_outlined,
                          label: 'Experience',
                          value: d.experienceYears != null
                              ? '${d.experienceYears} years'
                              : 'Not provided',
                        ),
                        _DetailRow(
                          icon: Icons.badge_outlined,
                          label: 'PMDC Number',
                          value: d.pmdcNumber.isNotEmpty
                              ? d.pmdcNumber
                              : 'Not provided',
                        ),
                        if (d.about.isNotEmpty) ...[
                          const Divider(height: 20),
                          const Text(
                            'About',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            d.about,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  TurnlyCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Schedule & Timings',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _openEdit,
                              child: Text(
                                missingTiming ? 'Set Timing' : 'Change',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (_loadingShifts)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (_shifts.isEmpty && !d.hasSchedule)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'No schedule added yet. Patients cannot book tokens for Dr. ${d.name} until timing is set.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.amber.shade900,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        else if (_shifts.isNotEmpty) ...[
                          ..._shifts.map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 5),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryExtraLight,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(
                                      child: Text(
                                        s.dayOfWeek,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12.5,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      '${_format24To12(s.startTime)} – ${_format24To12(s.endTime)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${s.totalTokens} tokens · ${s.slotMinutes}m',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(height: 18),
                          Text(
                            'Walk-in reserved: ${_shifts.first.walkinReserve}/day • Book ahead: ${_shifts.first.advanceBookingDays} days',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ] else
                          Text(
                            '${d.scheduleDays.join(', ')} • ${d.dailyTokenLimit} tokens/day',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Container(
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: CustomButton(
                          label: 'Edit Details',
                          onPressed: _openEdit,
                          icon: Icons.edit_outlined,
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 54,
                        child: OutlinedButton.icon(
                          onPressed: () => Get.toNamed(
                            AppRoutes.leaveHolidays,
                            arguments: d,
                          ),
                          icon: const Icon(Icons.event_busy_outlined, size: 18),
                          label: const Text('Leave'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryDark,
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _toggleStatus,
                          icon: Icon(
                            d.isOnLeave
                                ? Icons.check_circle_outline_rounded
                                : Icons.pause_circle_outline_rounded,
                            size: 18,
                          ),
                          label: Text(
                            d.isOnLeave ? 'Mark Available' : 'Mark On Leave',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _confirmDelete,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.error,
                          ),
                          label: const Text(
                            'Delete Doctor',
                            style: TextStyle(color: AppColors.error),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: AppColors.error.withValues(alpha: 0.45),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
