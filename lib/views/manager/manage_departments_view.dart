import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/department_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/mobile_ui.dart';

/// Step 4: Manager Departments Screen.
/// Master-list searchable multi-select, "Other" Admin request, active toggle, and delete confirmation.
class ManageDepartmentsView extends StatefulWidget {
  final bool embedded;

  const ManageDepartmentsView({super.key, this.embedded = false});

  @override
  State<ManageDepartmentsView> createState() => _ManageDepartmentsViewState();
}

class _ManageDepartmentsViewState extends State<ManageDepartmentsView> {
  final _searchC = TextEditingController();
  ManagerViewModel get _vm => Get.find<ManagerViewModel>();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _vm.loadDepartments();
      _vm.loadMasterDepartments();
    });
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

  Future<void> _openAddDepartmentSheet() async {
    await _vm.loadMasterDepartments();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _MasterDepartmentPickerSheet(vm: _vm),
    );
  }

  Future<void> _confirmDelete(DepartmentModel dept) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Delete ${dept.name}?'),
        content: Text(
          dept.doctorCount > 0
              ? 'This department has ${dept.doctorCount} doctor(s) assigned. Reassign or remove them before deleting.'
              : 'Are you sure you want to remove "${dept.name}" from your hospital?',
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
      await _vm.deleteDepartment(dept.departmentId);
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
                      'Departments',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Pick from standard medical departments',
                      style: TextStyle(fontSize: 12.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: _openAddDepartmentSheet,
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
              hintText: 'Search your hospital departments...',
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
        Expanded(
          child: Obx(() {
            if (_vm.isLoading.value && _vm.departments.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: TurnlyShimmerList(itemCount: 4),
              );
            }
            final filtered = _vm.departments.where((d) {
              if (_query.isEmpty) return true;
              return d.name.toLowerCase().contains(_query);
            }).toList();

            if (filtered.isEmpty) {
              return _buildEmptyState();
            }

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _vm.loadDepartments,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                itemCount: filtered.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, idx) => _DepartmentCard(
                  dept: filtered[idx],
                  onToggle: (val) => _vm.toggleDepartment(filtered[idx], val),
                  onDelete: () => _confirmDelete(filtered[idx]),
                ),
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
    final hasQuery = _query.isNotEmpty;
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
              Text(
                hasQuery ? 'No Matching Department' : 'No Departments Added Yet',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                hasQuery
                    ? 'Try another search word or add a new department.'
                    : 'Tap "+ Add Department" to pick departments from the standard list.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              CustomButton(
                label: '+ Add Department',
                onPressed: _openAddDepartmentSheet,
                icon: Icons.add_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DepartmentCard extends StatelessWidget {
  final DepartmentModel dept;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  const _DepartmentCard({
    required this.dept,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPending = dept.isPendingApproval;
    return TurnlyCard(
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isPending
                  ? Colors.orange.shade50
                  : AppColors.primaryExtraLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.local_hospital_rounded,
              color: isPending ? Colors.orange.shade700 : AppColors.primary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dept.name,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${dept.doctorCount} Doctor${dept.doctorCount == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    TurnlyStatusPill(
                      label: isPending
                          ? 'Pending Admin Approval'
                          : (dept.isActive ? 'Active' : 'Inactive'),
                      textColor: isPending
                          ? Colors.orange.shade800
                          : (dept.isActive
                              ? AppColors.primaryDark
                              : AppColors.textSecondary),
                      bg: isPending
                          ? Colors.orange.shade50
                          : (dept.isActive
                              ? AppColors.primaryExtraLight
                              : const Color(0xFFEFF3F6)),
                      showDot: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Switch(
            value: dept.isActive,
            activeThumbColor: AppColors.primary,
            onChanged: isPending ? null : onToggle,
          ),
          IconButton(
            tooltip: 'Delete Department',
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}

class _MasterDepartmentPickerSheet extends StatefulWidget {
  final ManagerViewModel vm;

  const _MasterDepartmentPickerSheet({required this.vm});

  @override
  State<_MasterDepartmentPickerSheet> createState() =>
      _MasterDepartmentPickerSheetState();
}

class _MasterDepartmentPickerSheetState
    extends State<_MasterDepartmentPickerSheet> {
  final _searchC = TextEditingController();
  final Set<int> _selectedIds = <int>{};

  @override
  void dispose() {
    _searchC.dispose();
    super.dispose();
  }

  Future<void> _openOtherRequestDialog() async {
    final nameC = TextEditingController();
    final descC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Request Other Department'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'If a department is missing from the list, request it here. Admin will review and approve it.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: nameC,
              label: 'Department Name',
              hint: 'e.g., Sports Medicine',
            ),
            const SizedBox(height: 10),
            CustomTextField(
              controller: descC,
              label: 'Note (Optional)',
              hint: 'Short description',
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
            child: const Text('Submit', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true && nameC.text.trim().isNotEmpty) {
      final sent = await widget.vm.requestOtherDepartment(
        name: nameC.text.trim(),
        description: descC.text.trim(),
      );
      if (sent && mounted) Navigator.pop(context);
    }
    nameC.dispose();
    descC.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.85;
    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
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
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Departments',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Tap multiple departments to add at once',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: _openOtherRequestDialog,
                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                  label: const Text('Other'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchC,
              onChanged: (q) => widget.vm.loadMasterDepartments(search: q),
              decoration: InputDecoration(
                hintText: 'Search Cardiology, Pediatric, Dental...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: const Color(0xFFF3F6F9),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: Obx(() {
              final list = widget.vm.masterDepartments;
              if (widget.vm.isPortalLoading.value && list.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (list.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'No matching department found in master list.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _openOtherRequestDialog,
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text('Request "Other" to Admin'),
                      ),
                    ],
                  ),
                );
              }
              return ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final m = list[i];
                  final added = m.alreadyAdded;
                  final picked = _selectedIds.contains(m.id);
                  return CheckboxListTile(
                    value: added || picked,
                    activeColor: added ? Colors.grey : AppColors.primary,
                    title: Text(
                      m.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: added
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                      ),
                    ),
                    subtitle: added
                        ? const Text(
                            'Already added to your hospital',
                            style: TextStyle(fontSize: 12),
                          )
                        : null,
                    onChanged: added
                        ? null
                        : (v) {
                            setState(() {
                              if (v == true) {
                                _selectedIds.add(m.id);
                              } else {
                                _selectedIds.remove(m.id);
                              }
                            });
                          },
                  );
                },
              );
            }),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: Obx(
                () => CustomButton(
                  label: _selectedIds.isEmpty
                      ? 'Select Departments Above'
                      : 'Add ${_selectedIds.length} Department${_selectedIds.length == 1 ? '' : 's'}',
                  isLoading: widget.vm.isPortalLoading.value,
                  onPressed: _selectedIds.isEmpty
                      ? null
                      : () async {
                          final ok = await widget.vm
                              .addDepartmentsBulk(_selectedIds.toList());
                          if (ok && context.mounted) Navigator.pop(context);
                        },
                  icon: Icons.check_rounded,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
