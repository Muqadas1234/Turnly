import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../utils/token_display.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/mobile_ui.dart';
import 'filtered_hospitals_view.dart';
import 'hospital_detail_view.dart';
import 'my_token_view.dart';
import 'widgets/select_city_sheet.dart';

/// Screen 1 from Patient Mockup:
/// - "Your city" + [Change] -> opens SelectCitySheet (Screen 2)
/// - Search doctor, hospital or department
/// - Active token live card
/// - 3x3 "Choose a department" grid + "Browse hospitals in [City]" -> opens FilteredHospitalsView (Screen 3)
/// - Live filtered Verified Hospitals list below when searching
class PatientHomeTab extends StatefulWidget {
  const PatientHomeTab({super.key});

  @override
  State<PatientHomeTab> createState() => _PatientHomeTabState();
}

class _PatientHomeTabState extends State<PatientHomeTab> {
  final PatientViewModel _patientVm = Get.isRegistered<PatientViewModel>()
      ? Get.find<PatientViewModel>()
      : Get.put(PatientViewModel());
  final TextEditingController _searchController = TextEditingController();
  Timer? _pollTimer;

  static const List<(String, String, IconData)> _quickDepartments = [
    ('Cardiology', 'Cardiology', Icons.favorite_outline_rounded),
    ('Eye', 'Ophthalmology', Icons.visibility_outlined),
    ('ENT', 'ENT', Icons.hearing_rounded),
    ('Pediatrics', 'Pediatrics', Icons.child_care_rounded),
    ('Dental', 'Dental', Icons.mood_rounded),
    ('Gynecology', 'Gynecology', Icons.pregnant_woman_rounded),
    ('Skin', 'Dermatology', Icons.face_retouching_natural_rounded),
    ('Orthopedics', 'Orthopedics', Icons.accessibility_new_rounded),
    ('More', '', Icons.grid_view_rounded),
  ];

  static const List<(String, IconData)> _moreDepartments = [
    ('General Medicine', Icons.medical_services_outlined),
    ('Neurology', Icons.psychology_outlined),
    ('Gastroenterology', Icons.medical_information_outlined),
    ('Urology', Icons.water_drop_outlined),
    ('Psychiatry', Icons.self_improvement_rounded),
    ('Radiology', Icons.document_scanner_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _patientVm.fetchActiveToken();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) _patientVm.fetchActiveToken();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCitySelector() async {
    final chosen = await SelectCitySheet.show(context, _patientVm);
    if (chosen != null && mounted) {
      _searchController.clear();
      _patientVm.currentSearchQuery.value = '';
      await _patientVm.setCityFilter(chosen);
      setState(() {});
    }
  }

  void _openFilteredHospitals({String department = ''}) {
    Get.to(
      () => FilteredHospitalsView(
        initialCity: _patientVm.selectedCity.value,
        initialDepartment: department,
      ),
    );
  }

  Future<void> _showMoreDepartmentsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'All Departments',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _moreDepartments.map((d) {
                return ActionChip(
                  avatar: Icon(d.$2, size: 17, color: AppColors.primary),
                  label: Text(
                    d.$1,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  backgroundColor: AppColors.primaryExtraLight,
                  side: BorderSide.none,
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openFilteredHospitals(department: d.$1);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: () async {
          await _patientVm.refreshCatalog();
          await _patientVm.fetchActiveToken();
        },
        color: AppColors.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: TurnlyHeroHeader(
                bottomRadius: 28,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your city',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Obx(() {
                                final city = _patientVm.selectedCity.value;
                                return Text(
                                  city == 'All' ? 'All Cities' : city,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _openCitySelector,
                          style: TextButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primaryDark,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Text(
                            'Change',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => Get.toNamed(AppRoutes.alerts),
                            child: const SizedBox(
                              width: 42,
                              height: 42,
                              child: Icon(
                                Icons.notifications_none_rounded,
                                size: 22,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) {
                          _patientVm.search(value);
                          setState(() {});
                        },
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search doctor, hospital or department',
                          hintStyle: const TextStyle(
                            color: AppColors.textHint,
                            fontSize: 13.5,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: AppColors.textHint,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    _patientVm.search('');
                                    setState(() {});
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Next Token Live Banner
                  Obx(() {
                    final token = _patientVm.activeToken.value;
                    if (token == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: _buildActiveTokenBanner(token),
                    );
                  }),

                  // Choose a department header + See all
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Choose a department',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: _showMoreDepartmentsSheet,
                        child: const Text(
                          'See all',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Clean 3x3 Department Grid
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.25,
                    ),
                    itemCount: _quickDepartments.length,
                    itemBuilder: (_, idx) {
                      final item = _quickDepartments[idx];
                      return TurnlyCard(
                        padding: const EdgeInsets.all(10),
                        radius: 16,
                        onTap: item.$2.isEmpty
                            ? _showMoreDepartmentsSheet
                            : () =>
                                _openFilteredHospitals(department: item.$2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(item.$3, color: AppColors.primary, size: 22),
                            const SizedBox(height: 6),
                            Text(
                              item.$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Browse hospitals in [City] outline button
                  Obx(() {
                    final city = _patientVm.selectedCity.value;
                    final label = city == 'All'
                        ? 'Browse all approved hospitals'
                        : 'Browse hospitals in $city';
                    return SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => _openFilteredHospitals(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 22),

                  // Live Verified Hospitals in selected city / search
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Obx(() {
                        final city = _patientVm.selectedCity.value;
                        final heading = _searchController.text.trim().isNotEmpty
                            ? 'Search Results'
                            : (city == 'All'
                                ? 'Verified Hospitals'
                                : 'Hospitals in $city');
                        return Text(
                          heading,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        );
                      }),
                      TextButton(
                        onPressed: () => _openFilteredHospitals(),
                        child: const Text(
                          'See all',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  Obx(() {
                    if (_patientVm.isLoading.value &&
                        _patientVm.hospitals.isEmpty) {
                      return const TurnlyShimmerList(
                        itemCount: 3,
                        itemHeight: 110,
                      );
                    }
                    final list = _patientVm.hospitals;
                    if (list.isEmpty) {
                      return const TurnlyCard(
                        padding: EdgeInsets.all(22),
                        child: Column(
                          children: [
                            Text(
                              'No hospitals match your filter.',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Try switching city or clearing the search box.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    final preview = list.take(4).toList();
                    return Column(
                      children: [
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          itemCount: preview.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, idx) =>
                              _buildHospitalCard(preview[idx]),
                        ),
                        if (list.length > 4) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: () => _openFilteredHospitals(),
                              icon: const Icon(
                                Icons.local_hospital_outlined,
                                size: 18,
                              ),
                              label: Text(
                                'See all ${list.length} hospitals',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primaryDark,
                                side: const BorderSide(
                                  color: AppColors.primary,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  }),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTokenBanner(Map<String, dynamic> token) {
    final info = TokenInfo(token);
    final hospName = (token['hospital_name'] ?? 'Hospital').toString();
    final nowServing = token['now_serving'];
    final ahead = info.ahead;

    return GestureDetector(
      onTap: () => Get.to(() => MyTokenView(token: token)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: info.phase == TokenPhase.serving
              ? AppColors.servingGradient
              : AppColors.heroGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppColors.primaryShadow,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your next token',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.white.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Token #${info.number} at $hospName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      'Dr. ${info.doctor}',
                      if (nowServing != null) 'Now serving: #$nowServing' else if (ahead != null) '$ahead ahead',
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.white.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHospitalCard(Map<String, dynamic> hospital) {
    final name = (hospital['name'] ?? 'Hospital').toString();
    final city = (hospital['city'] ?? '').toString();
    final address = (hospital['address'] ?? city).toString();
    final doctorsCount = int.tryParse(
          (hospital['doctor_count'] ?? hospital['doctors_count'] ?? 0)
              .toString(),
        ) ??
        0;
    final minFee = int.tryParse((hospital['min_fee'] ?? 0).toString()) ?? 0;
    final bookingEnabled = hospital['booking_enabled'] != false;
    final hospitalId = int.tryParse(hospital['id']?.toString() ?? '0') ?? 0;

    return TurnlyCard(
      onTap: () {
        Get.to(
          () => HospitalDetailView(
            hospitalId: hospitalId,
            hospitalName: name,
          ),
        );
      },
      padding: const EdgeInsets.all(16),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TurnlyStatusPill(
                label: bookingEnabled ? 'Open today' : 'Paused',
                bg: bookingEnabled
                    ? const Color(0xFFE7F7F0)
                    : Colors.amber.shade50,
                textColor: bookingEnabled
                    ? const Color(0xFF0E7A55)
                    : Colors.amber.shade900,
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            [address, city].where((s) => s.isNotEmpty).join(', '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  [
                    '$doctorsCount doctor${doctorsCount == 1 ? '' : 's'}',
                    if (minFee > 0) 'Fee from Rs. $minFee',
                  ].join(' · '),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
