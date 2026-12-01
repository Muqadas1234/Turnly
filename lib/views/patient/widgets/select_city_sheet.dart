import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/app_colors.dart';
import '../../../viewmodels/patient_viewmodel.dart';
import '../../../widgets/custom_button.dart';

/// Screen 2 from Patient Mockup: "Select your city"
/// Clean searchable list of cities with real hospital counts + "All Cities" option + docked Confirm button.
class SelectCitySheet extends StatefulWidget {
  final PatientViewModel vm;

  const SelectCitySheet({super.key, required this.vm});

  static Future<String?> show(BuildContext context, PatientViewModel vm) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SelectCitySheet(vm: vm),
    );
  }

  @override
  State<SelectCitySheet> createState() => _SelectCitySheetState();
}

class _SelectCitySheetState extends State<SelectCitySheet> {
  final _searchC = TextEditingController();
  String _query = '';
  late String _pickedCity;

  @override
  void initState() {
    super.initState();
    _pickedCity = widget.vm.selectedCity.value;
  }

  @override
  void dispose() {
    _searchC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height * 0.85;
    return Container(
      height: h,
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 14, 16),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: AppColors.softShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(10),
                    ),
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
                            'Home',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Select your city',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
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
                    hintText: 'Search city',
                    hintStyle: const TextStyle(color: AppColors.textHint),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                    ),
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

          Expanded(
            child: Obx(() {
              final counts = widget.vm.cityHospitalCounts.toList();
              final cities = widget.vm.availableCities
                  .where((c) => c != 'All')
                  .toList();

              final items = <_CityItem>[];
              if (counts.isNotEmpty) {
                for (final c in counts) {
                  final name = (c['city'] ?? '').toString().trim();
                  if (name.isEmpty) continue;
                  final count =
                      int.tryParse((c['hospital_count'] ?? 0).toString()) ?? 0;
                  items.add(_CityItem(name: name, hospitalCount: count));
                }
              } else {
                for (final c in cities) {
                  items.add(_CityItem(name: c));
                }
              }

              final filtered = items
                  .where((i) =>
                      _query.isEmpty || i.name.toLowerCase().contains(_query))
                  .toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      'CITIES WITH HOSPITALS',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  _CityOptionRow(
                    name: 'All Cities',
                    subtitle: 'Show approved hospitals everywhere',
                    selected: _pickedCity == 'All',
                    onTap: () => setState(() => _pickedCity = 'All'),
                  ),
                  ...filtered.map(
                    (c) => _CityOptionRow(
                      name: c.name,
                      subtitle: c.hospitalCount != null
                          ? '${c.hospitalCount} hospital${c.hospitalCount == 1 ? '' : 's'}'
                          : null,
                      selected: _pickedCity == c.name,
                      onTap: () => setState(() => _pickedCity = c.name),
                    ),
                  ),
                  if (filtered.isEmpty && _query.isNotEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'No matching city found.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    ),
                ],
              );
            }),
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
              child: CustomButton(
                label: _pickedCity == 'All'
                    ? 'Show All Cities'
                    : 'Confirm $_pickedCity',
                onPressed: () => Navigator.pop(context, _pickedCity),
                icon: Icons.check_rounded,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CityItem {
  final String name;
  final int? hospitalCount;

  const _CityItem({required this.name, this.hospitalCount});
}

class _CityOptionRow extends StatelessWidget {
  final String name;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _CityOptionRow({
    required this.name,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: selected ? AppColors.primaryExtraLight : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Icon(
          Icons.location_on_outlined,
          color: selected ? AppColors.primary : AppColors.textSecondary,
        ),
        title: Text(
          name,
          style: TextStyle(
            fontSize: 15,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? AppColors.primaryDark : AppColors.textPrimary,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (subtitle != null)
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.primaryDark
                      : AppColors.textSecondary,
                ),
              ),
            if (selected) ...[
              const SizedBox(width: 8),
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ],
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
