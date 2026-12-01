import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../models/department_model.dart';
import '../../../utils/app_colors.dart';
import '../../../viewmodels/manager_viewmodel.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_text_field.dart';

/// Clean Searchable Department Picker Sheet:
/// - Unified searchable list of all standard departments with icons
/// - Prominent "Other (Not listed? Type your own)" toggle card that expands inline (no extra popup)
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
  final _otherNameC = TextEditingController();
  String _query = '';
  bool _resolving = false;
  bool _showOtherInput = false;

  static const Map<String, (String, IconData)> _deptMeta = {
    'cardiology': ('Cardiology (Dil)', Icons.favorite_outline_rounded),
    'pediatrics': ('Pediatrics (Bachon ka)', Icons.child_care_rounded),
    'dental': ('Dental (Daant)', Icons.mood_rounded),
    'dermatology': ('Dermatology (Jild)', Icons.face_retouching_natural_rounded),
    'ent': ('ENT (Naak, Kaan, Gala)', Icons.hearing_rounded),
    'ophthalmology': ('Eye / Ophthalmology (Aankhein)', Icons.visibility_outlined),
    'eye': ('Eye (Aankhein)', Icons.visibility_outlined),
    'gastroenterology': ('Gastroenterology (Pait)', Icons.medical_information_outlined),
    'general medicine': ('General Physician / OPD', Icons.medical_services_outlined),
    'gynecology': ('Gynecology (Khawateen)', Icons.pregnant_woman_rounded),
    'orthopedics': ('Orthopedics (Haddiyan)', Icons.accessibility_new_rounded),
    'neurology': ('Neurology (Dimagh / Asaab)', Icons.psychology_outlined),
    'urology': ('Urology (Gurde)', Icons.water_drop_outlined),
    'psychiatry': ('Psychiatry (Nafsiyat)', Icons.self_improvement_rounded),
    'radiology': ('Radiology / X-Ray', Icons.document_scanner_outlined),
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
    _otherNameC.dispose();
    super.dispose();
  }

  (String, IconData) _metaFor(String rawName) {
    final lower = rawName.trim().toLowerCase();
    for (final e in _deptMeta.entries) {
      if (lower == e.key || lower.contains(e.key)) {
        return e.value;
      }
    }
    return (rawName, Icons.local_hospital_outlined);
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

  Future<void> _submitOtherDepartment() async {
    final name = _otherNameC.text.trim();
    if (name.isEmpty) {
      Get.snackbar('Enter department name', 'Please type the department name.');
      return;
    }
    setState(() => _resolving = true);
    final sent = await widget.vm.requestOtherDepartment(name: name);
    if (!mounted) return;
    setState(() => _resolving = false);
    if (sent) {
      final created = widget.vm.departments.firstWhereOrNull(
        (d) => d.name.toLowerCase() == name.toLowerCase(),
      );
      if (created != null) {
        Navigator.pop(context, created);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height * 0.88;
    return Container(
      height: h,
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Header card
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: AppColors.softShadow,
            ),
            padding: const EdgeInsets.fromLTRB(20, 10, 14, 16),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5DCE3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select Department',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Search from list or choose Other to type manually',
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
                const SizedBox(height: 12),
                TextField(
                  controller: _searchC,
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Search Cardiology, Eye, Dental, Child...',
                    hintStyle: const TextStyle(
                      color: AppColors.textHint,
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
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
                    fillColor: const Color(0xFFF3F6F9),
                    contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (_resolving) const LinearProgressIndicator(minHeight: 3),

          Expanded(
            child: Obx(() {
              final loading = widget.vm.isPortalLoading.value;
              final hospitalDepts = widget.vm.departments;
              final masters = widget.vm.masterDepartments;

              // Build unified list: master departments + any custom hospital-only departments
              final masterNamesLower =
                  masters.map((m) => m.name.trim().toLowerCase()).toSet();
              final customHospitalDepts = hospitalDepts
                  .where(
                    (d) =>
                        !masterNamesLower.contains(d.name.trim().toLowerCase()),
                  )
                  .toList();

              final filteredMasters = masters.where((m) {
                if (_query.isEmpty) return true;
                final (label, _) = _metaFor(m.name);
                return label.toLowerCase().contains(_query) ||
                    m.name.toLowerCase().contains(_query);
              }).toList()
                ..sort((a, b) => a.name.compareTo(b.name));

              final filteredCustom = customHospitalDepts.where((d) {
                if (_query.isEmpty) return true;
                return d.name.toLowerCase().contains(_query);
              }).toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                children: [
                  // Inline "Other" expandable card right at top if no matches or toggled
                  _buildOtherCard(),
                  const SizedBox(height: 12),

                  if (loading && masters.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    ...filteredCustom.map((dept) {
                      final isSelected =
                          int.tryParse(dept.departmentId) ==
                          widget.selectedDepartmentId;
                      return _DepartmentRowTile(
                        title: dept.name,
                        subtitle: dept.isPendingApproval
                            ? 'Custom • Pending Admin Approval'
                            : 'Hospital Department',
                        icon: Icons.local_hospital_outlined,
                        isSelected: isSelected,
                        onTap: () => Navigator.pop(context, dept),
                      );
                    }),
                    ...filteredMasters.map((m) {
                      final (label, icon) = _metaFor(m.name);
                      final linked = hospitalDepts.firstWhereOrNull(
                        (d) =>
                            d.masterDepartmentId == '${m.id}' ||
                            d.name.trim().toLowerCase() ==
                                m.name.trim().toLowerCase(),
                      );
                      final isSelected = linked != null &&
                          int.tryParse(linked.departmentId) ==
                              widget.selectedDepartmentId;
                      return _DepartmentRowTile(
                        title: label,
                        subtitle: linked != null ? 'Added to hospital' : null,
                        icon: icon,
                        isSelected: isSelected,
                        onTap: () => linked != null
                            ? Navigator.pop(context, linked)
                            : _selectMaster(m),
                      );
                    }),
                    if (filteredMasters.isEmpty && filteredCustom.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Column(
                          children: [
                            const Text(
                              'No department found matching your search.',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () {
                                setState(() {
                                  _showOtherInput = true;
                                  _otherNameC.text = _searchC.text.trim();
                                });
                              },
                              icon: const Icon(Icons.edit_rounded, size: 18),
                              label: const Text('Use "Other" to Type It'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildOtherCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _showOtherInput
              ? AppColors.primary
              : AppColors.primary.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _showOtherInput = !_showOtherInput),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primaryExtraLight,
                  child: Icon(
                    Icons.add_circle_outline_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Other Department (Type Manually)',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      Text(
                        'Not in list? Type name & submit to Admin',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  _showOtherInput
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
          if (_showOtherInput) ...[
            const SizedBox(height: 12),
            CustomTextField(
              controller: _otherNameC,
              label: 'Department Name',
              hint: 'e.g., Rheumatology',
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 10),
            CustomButton(
              label: 'Add & Select Department',
              height: 46,
              isLoading: _resolving,
              onPressed: _submitOtherDepartment,
              icon: Icons.check_rounded,
            ),
          ],
        ],
      ),
    );
  }
}

class _DepartmentRowTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _DepartmentRowTile({
    required this.title,
    this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primaryExtraLight : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : AppColors.primaryExtraLight,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? AppColors.primaryDark : AppColors.textPrimary,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              )
            : null,
        trailing: Icon(
          isSelected ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
          color: isSelected ? AppColors.primary : AppColors.textHint,
        ),
        onTap: onTap,
      ),
    );
  }
}
