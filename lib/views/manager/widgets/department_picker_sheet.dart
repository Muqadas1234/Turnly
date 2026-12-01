import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../models/department_model.dart';
import '../../../utils/app_colors.dart';
import '../../../viewmodels/manager_viewmodel.dart';
import '../../../widgets/custom_text_field.dart';

/// Screen 3 from the Manager UI: inline searchable "Select Department" sheet
/// showing RECENTLY USED (this hospital's departments) and ALL DEPARTMENTS (master list),
/// with zero separate Departments management screen required.
class DepartmentPickerSheet extends StatefulWidget {
  final ManagerViewModel vm;
  final int? selectedDepartmentId;

  const DepartmentPickerSheet({
    super.key,
    required this.vm,
    this.selectedDepartmentId,
  });

  static Future<DepartmentModel?> show(
    BuildContext context, {
    required ManagerViewModel vm,
    int? selectedDepartmentId,
  }) {
    return showModalBottomSheet<DepartmentModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DepartmentPickerSheet(
        vm: vm,
        selectedDepartmentId: selectedDepartmentId,
      ),
    );
  }

  @override
  State<DepartmentPickerSheet> createState() => _DepartmentPickerSheetState();
}

class _DepartmentPickerSheetState extends State<DepartmentPickerSheet> {
  final _searchC = TextEditingController();
  String _query = '';
  bool _resolving = false;

  static const Map<String, String> _friendlyHints = {
    'cardiology': 'Cardiology (Dil)',
    'pediatrics': 'Pediatrics (Bachon ka)',
    'dental': 'Dental (Daant)',
    'dermatology': 'Dermatology (Jild)',
    'ent': 'ENT (Naak, Kaan, Gala)',
    'ophthalmology': 'Eye / Ophthalmology (Aankhein)',
    'eye': 'Eye (Aankhein)',
    'gastroenterology': 'Gastroenterology (Pait)',
    'general medicine': 'General Physician / OPD',
    'gynecology': 'Gynecology (Khawateen)',
    'orthopedics': 'Orthopedics (Haddiyan)',
    'neurology': 'Neurology (Dimagh / Asaab)',
    'urology': 'Urology (Gurde)',
    'psychiatry': 'Psychiatry (Nafsiyat)',
    'radiology': 'Radiology / X-Ray',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.vm.loadDepartments();
      widget.vm.loadMasterDepartments();
    });
  }

  @override
  void dispose() {
    _searchC.dispose();
    super.dispose();
  }

  String _displayName(String raw) {
    final lower = raw.trim().toLowerCase();
    for (final entry in _friendlyHints.entries) {
      if (lower == entry.key || lower.contains(entry.key)) {
        return entry.value;
      }
    }
    return raw;
  }

  Future<void> _selectMaster(MasterDepartmentModel master) async {
    if (_resolving) return;
    setState(() => _resolving = true);
    final dept = await widget.vm.ensureDepartmentForMaster(master);
    if (!mounted) return;
    setState(() => _resolving = false);
    if (dept != null) {
      Navigator.pop(context, dept);
    } else {
      Get.snackbar('Could not select', 'Please check connection and try again.');
    }
  }

  Future<void> _openOtherRequestDialog() async {
    final nameC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Request Other Department'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter department name if not listed. It will be added for your hospital and sent to Admin.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: nameC,
              label: 'Department Name',
              hint: 'e.g., Rheumatology',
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
            child: const Text('Request', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true && nameC.text.trim().isNotEmpty) {
      final requested = await widget.vm.requestOtherDepartment(
        name: nameC.text.trim(),
      );
      if (requested && mounted) {
        final created = widget.vm.departments.firstWhereOrNull(
          (d) => d.name.toLowerCase() == nameC.text.trim().toLowerCase(),
        );
        if (created != null) {
          Navigator.pop(context, created);
        }
      }
    }
    nameC.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height * 0.88;
    return Container(
      height: h,
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD5DCE3),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Department',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Tap any department to select it',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchC,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search department',
                hintStyle: const TextStyle(color: AppColors.textHint),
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
          if (_resolving) const LinearProgressIndicator(minHeight: 2),
          const SizedBox(height: 8),
          Expanded(
            child: Obx(() {
              final recent = widget.vm.departments.where((d) {
                if (_query.isEmpty) return true;
                return _displayName(d.name).toLowerCase().contains(_query);
              }).toList();

              final masters = widget.vm.masterDepartments.where((m) {
                if (_query.isEmpty) return true;
                return _displayName(m.name).toLowerCase().contains(_query);
              }).toList()
                ..sort((a, b) => a.name.compareTo(b.name));

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                children: [
                  if (recent.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: Text(
                        'RECENTLY USED',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    ...recent.map((d) {
                      final isSelected =
                          int.tryParse(d.departmentId) == widget.selectedDepartmentId;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryExtraLight
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          title: Text(
                            _displayName(d.name),
                            style: TextStyle(
                              fontWeight:
                                  isSelected ? FontWeight.w800 : FontWeight.w600,
                              color: isSelected
                                  ? AppColors.primaryDark
                                  : AppColors.textPrimary,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: AppColors.primary,
                                )
                              : null,
                          onTap: () => Navigator.pop(context, d),
                        ),
                      );
                    }),
                    const Divider(height: 20),
                  ],
                  const Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Text(
                      'ALL DEPARTMENTS',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  if (masters.isEmpty && widget.vm.isPortalLoading.value)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    ...masters.map((m) {
                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                        title: Text(
                          _displayName(m.name),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        onTap: () => _selectMaster(m),
                      );
                    }),
                  const Divider(height: 22),
                  ListTile(
                    leading: const CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primaryExtraLight,
                      child: Icon(
                        Icons.add_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ),
                    title: const Text(
                      'Other department (Request Admin)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    onTap: _openOtherRequestDialog,
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}
