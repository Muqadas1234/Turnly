import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';
import 'hospital_detail_view.dart';
import 'widgets/select_city_sheet.dart';

/// Screen 3 from Patient Mockup: "[City], [Department] -> Hospitals (N)"
/// Displays approved hospitals matching the selected city and optional department,
/// showing doctor count, minimum fee, open status, and "View Doctors".
class FilteredHospitalsView extends StatefulWidget {
  final String? initialCity;
  final String? initialDepartment;

  const FilteredHospitalsView({
    super.key,
    this.initialCity,
    this.initialDepartment,
  });

  @override
  State<FilteredHospitalsView> createState() => _FilteredHospitalsViewState();
}

class _FilteredHospitalsViewState extends State<FilteredHospitalsView> {
  final PatientViewModel _vm = Get.find<PatientViewModel>();
  final _searchC = TextEditingController();

  late String _city;
  late String _department;
  bool _onlyOpenToday = false;
  bool _loading = true;
  List<Map<String, dynamic>> _hospitals = [];

  @override
  void initState() {
    super.initState();
    final args = Get.arguments is Map ? Get.arguments as Map : {};
    _city = widget.initialCity ??
        (args['city']?.toString() ?? _vm.selectedCity.value);
    _department =
        widget.initialDepartment ?? (args['department']?.toString() ?? '');
    _load();
  }

  @override
  void dispose() {
    _searchC.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.getHospitals(
        city: _city == 'All' || _city.isEmpty ? null : _city,
        department: _department.isEmpty ? null : _department,
        search: _searchC.text.trim().isEmpty ? null : _searchC.text.trim(),
      );
      if (res['success'] == true && res['hospitals'] is List) {
        _hospitals = (res['hospitals'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else {
        _hospitals = [];
      }
    } catch (_) {
      _hospitals = [];
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickCity() async {
    final chosen = await SelectCitySheet.show(context, _vm);
    if (chosen != null && mounted) {
      _vm.setCityFilter(chosen);
      setState(() => _city = chosen);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayed = _onlyOpenToday
        ? _hospitals.where((h) => h['booking_enabled'] != false).toList()
        : _hospitals;

    final breadcrumb = [
      _city == 'All' ? 'All Cities' : _city,
      if (_department.isNotEmpty) _department,
    ].join(', ');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 26,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    TurnlyBackButton(dark: true, onTap: () => Get.back()),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            breadcrumb,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Hospitals (${displayed.length})',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: TextField(
                    controller: _searchC,
                    onChanged: (_) => _load(),
                    decoration: const InputDecoration(
                      hintText: 'Search hospital or area...',
                      hintStyle: TextStyle(
                        color: AppColors.textHint,
                        fontSize: 13.5,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: AppColors.primary,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (_department.isNotEmpty) ...[
                    InputChip(
                      label: Text(_department),
                      selected: true,
                      selectedColor: AppColors.primary,
                      labelStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                      deleteIconColor: Colors.white,
                      onDeleted: () {
                        setState(() => _department = '');
                        _load();
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                  FilterChip(
                    label: const Text('Open today'),
                    selected: _onlyOpenToday,
                    selectedColor: AppColors.primaryExtraLight,
                    onSelected: (v) => setState(() => _onlyOpenToday = v),
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    label: Text(_city == 'All' ? 'All Cities' : _city),
                    onPressed: _pickCity,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const SingleChildScrollView(
                    padding: EdgeInsets.all(16),
                    child: TurnlyShimmerList(itemCount: 4),
                  )
                : displayed.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: TurnlyCard(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.local_hospital_outlined,
                                  size: 42,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No Approved Hospitals Found',
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Try another city or clear the department filter.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                CustomButton(
                                  label: 'Show All Hospitals',
                                  onPressed: () {
                                    setState(() {
                                      _city = 'All';
                                      _department = '';
                                      _onlyOpenToday = false;
                                    });
                                    _load();
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _load,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                          children: [
                            ...displayed.map((h) => _buildHospitalCard(h)),
                            const SizedBox(height: 8),
                            const Center(
                              child: Text(
                                'Only hospitals approved by admin are shown.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildHospitalCard(Map<String, dynamic> h) {
    final id = int.tryParse((h['id'] ?? 0).toString()) ?? 0;
    final name = (h['name'] ?? 'Hospital').toString();
    final address = (h['address'] ?? '').toString();
    final city = (h['city'] ?? '').toString();
    final bookingOpen = h['booking_enabled'] != false;
    final docCount = int.tryParse((h['doctor_count'] ?? 0).toString()) ?? 0;
    final minFee = int.tryParse((h['min_fee'] ?? 0).toString()) ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TurnlyCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TurnlyStatusPill(
                  label: bookingOpen ? 'Open today' : 'Paused',
                  bg: bookingOpen
                      ? const Color(0xFFE7F7F0)
                      : Colors.amber.shade50,
                  textColor: bookingOpen
                      ? const Color(0xFF0E7A55)
                      : Colors.amber.shade900,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              [address, city].where((s) => s.isNotEmpty).join(', '),
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              [
                '$docCount doctor${docCount == 1 ? '' : 's'}',
                if (minFee > 0) 'Fee from Rs. $minFee',
              ].join(' · '),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 14),
            CustomButton(
              label: 'View Doctors',
              height: 46,
              onPressed: () {
                Get.to(
                  () => HospitalDetailView(
                    hospitalId: id,
                    hospitalName: name,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
