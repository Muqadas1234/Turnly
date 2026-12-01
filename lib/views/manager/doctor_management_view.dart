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

/// Portal Doctors Screen (Screen 4 + Add/Edit modal using Screen 2 & Screen 3).
/// Allows adding multiple doctors, picking departments inline via dropdown sheet,
/// setting unified Days + Shifts + Slot time, toggling Available/On Leave, and deleting.
class DoctorManagementView extends StatefulWidget {
  final bool embedded;

  const DoctorManagementView({super.key, this.embedded = false});

  @override
  State<DoctorManagementView> createState() => _DoctorManagementViewState();
}

class _DoctorManagementViewState extends State<DoctorManagementView> {
  final _searchC = TextEditingController();
  ManagerViewModel get _vm => Get.isRegistered<ManagerViewModel>()
      ? Get.find<ManagerViewModel>()
      : Get.put(ManagerViewModel(), permanent: true);
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshAll());
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _vm.loadMasterDepartments(),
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

  Future<void> _openDoctorEditor({DoctorModel? existing}) async {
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
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      existing == null ? 'Add Doctor' : 'Edit Doctor',
                      style: const TextStyle(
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
                existing: existing,
                finishButtonLabel: 'Save Doctor',
                onSavedAndDone: () => Navigator.pop(ctx),
                onSavedAndAddAnother: () {
                  Get.snackbar(
                    'Doctor added',
                    'Ready to add next doctor.',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: Colors.green.shade50,
                    colorText: Colors.green.shade900,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteDoctor(DoctorModel doc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Delete Dr. ${doc.name}?'),
        content: const Text(
          'Are you sure you want to remove this doctor from your hospital?',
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
          bottomRadius: 28,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 26),
          child: Row(
            children: [
              if (!widget.embedded) ...[
                TurnlyBackButton(dark: true, onTap: _goBack),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Obx(
                      () => Text(
                        'Doctors (${_vm.doctors.length} added)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const Text(
                      'Fees, working days & timings',
                      style: TextStyle(fontSize: 12.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openDoctorEditor(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add'),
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
              hintText: 'Search doctor or department...',
              hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textSecondary,
              ),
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
        Expanded(
          child: Obx(() {
            if (_vm.isPortalLoading.value && _vm.doctors.isEmpty) {
              return const SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: TurnlyShimmerList(itemCount: 4),
              );
            }
            final filtered = _vm.doctors.where((doc) {
              if (_query.isEmpty) return true;
              return doc.name.toLowerCase().contains(_query) ||
                  doc.departmentName.toLowerCase().contains(_query) ||
                  doc.specialization.toLowerCase().contains(_query);
            }).toList();

            if (filtered.isEmpty) {
              return _buildEmptyState();
            }

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _refreshAll,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                children: [
                  ...filtered.map(
                    (doc) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _DoctorListCard(
                        doctor: doc,
                        onTap: () => Get.toNamed(
                          AppRoutes.managerDoctorDetail,
                          arguments: doc,
                        )?.then((_) => _refreshAll()),
                        onEdit: () => _openDoctorEditor(existing: doc),
                        onLeave: () => Get.toNamed(
                          AppRoutes.leaveHolidays,
                          arguments: doc,
                        ),
                        onToggleStatus: () => _vm.toggleDoctorLeave(doc),
                        onDelete: () => _confirmDeleteDoctor(doc),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => _openDoctorEditor(),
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
                ],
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

  Widget _buildEmptyState() {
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
                _query.isNotEmpty ? 'No Matching Doctors' : 'No Doctors Added Yet',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Add your doctors with department, fee, days and timings so patients can book tokens.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              CustomButton(
                label: '+ Add Doctor',
                onPressed: () => _openDoctorEditor(),
                icon: Icons.person_add_alt_1_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DoctorListCard extends StatelessWidget {
  final DoctorModel doctor;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onLeave;
  final VoidCallback onToggleStatus;
  final VoidCallback onDelete;

  const _DoctorListCard({
    required this.doctor,
    required this.onTap,
    required this.onEdit,
    required this.onLeave,
    required this.onToggleStatus,
    required this.onDelete,
  });

  Uint8List? _decode(String raw) {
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
    final photoBytes = _decode(doctor.photoBase64);
    final missingTiming = !doctor.hasSchedule;
    final onLeaveStatus = doctor.isOnLeave;

    return TurnlyCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primaryExtraLight,
                backgroundImage:
                    photoBytes != null ? MemoryImage(photoBytes) : null,
                child: photoBytes == null
                    ? Text(
                        doctor.name.isNotEmpty
                            ? doctor.name[0].toUpperCase()
                            : 'D',
                        style: const TextStyle(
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            doctor.name.startsWith('Dr.')
                                ? doctor.name
                                : 'Dr. ${doctor.name}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        TurnlyStatusPill(
                          label: missingTiming
                              ? 'Timing missing'
                              : (onLeaveStatus ? 'On Leave' : 'Active'),
                          bg: missingTiming || onLeaveStatus
                              ? Colors.amber.shade50
                              : const Color(0xFFE7F7F0),
                          textColor: missingTiming || onLeaveStatus
                              ? Colors.amber.shade900
                              : const Color(0xFF0E7A55),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${doctor.departmentName}, Rs ${doctor.fee}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      missingTiming
                          ? 'Patients cannot see ${doctor.gender == 'Female' ? 'her' : 'him'} until timing is set.'
                          : '${doctor.scheduleDays.join(', ')} · ${doctor.dailyTokenLimit} tokens/day',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: missingTiming
                            ? Colors.amber.shade900
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton(
                      onPressed: onEdit,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(missingTiming ? 'Set timing' : 'Edit'),
                    ),
                    OutlinedButton(
                      onPressed: onLeave,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Leave'),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: onLeaveStatus ? 'Set Available' : 'Mark On Leave',
                onPressed: onToggleStatus,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  onLeaveStatus
                      ? Icons.check_circle_outline_rounded
                      : Icons.pause_circle_outline_rounded,
                  color: onLeaveStatus
                      ? AppColors.primary
                      : Colors.orange.shade800,
                ),
              ),
              IconButton(
                tooltip: 'Delete Doctor',
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
