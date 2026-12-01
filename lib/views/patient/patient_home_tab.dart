import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../utils/token_display.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/mobile_ui.dart';
import 'hospital_detail_view.dart';
import 'my_token_view.dart';

class PatientHomeTab extends StatefulWidget {
  const PatientHomeTab({super.key});

  @override
  State<PatientHomeTab> createState() => _PatientHomeTabState();
}

class _PatientHomeTabState extends State<PatientHomeTab> {
  final PatientViewModel _patientVm = Get.put(PatientViewModel());
  final AuthViewModel _authVm = Get.find<AuthViewModel>();
  final TextEditingController _searchController = TextEditingController();
  Timer? _pollTimer;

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

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _showCityFilterSheet() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Obx(() {
          final cities = _patientVm.availableCities;
          return Column(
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
              const SizedBox(height: 16),
              const Text(
                'Filter by City',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 10,
                children: cities.map((city) {
                  final selected = _patientVm.selectedCity.value == city;
                  return ChoiceChip(
                    label: Text(city),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.background,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppColors.textPrimary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: selected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    onSelected: (_) {
                      _searchController.clear();
                      _patientVm.setCityFilter(city);
                      setState(() {});
                      Get.back();
                    },
                  );
                }).toList(),
              ),
            ],
          );
        }),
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
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Obx(() {
                            final userName =
                                _authVm.currentUser.value?['name']?.toString() ??
                                    'Patient';
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_greetingText()}, $userName',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Find your hospital',
                                  style: TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                        Material(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => Get.toNamed(AppRoutes.alerts),
                            child: const SizedBox(
                              width: 44,
                              height: 44,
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
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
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
                                hintText:
                                    'Search hospital, city, department, or doctor...',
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
                        ),
                        const SizedBox(width: 10),
                        Material(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: _showCityFilterSheet,
                            child: const SizedBox(
                              width: 50,
                              height: 50,
                              child: Icon(
                                Icons.tune_rounded,
                                size: 22,
                                color: Colors.white,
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
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Active Token Live Boarding-Pass Card
                  Obx(() {
                    final token = _patientVm.activeToken.value;
                    if (token == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: _buildActiveTokenCard(token),
                    );
                  }),

                  // Quick Mobile Shortcuts Row
                  Row(
                    children: [
                      Expanded(
                        child: _quickActionPill(
                          icon: Icons.people_alt_outlined,
                          label: 'Family',
                          color: AppColors.skyBlue,
                          bg: AppColors.skyBlueBg,
                          onTap: () => Get.toNamed(AppRoutes.familyMembers),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _quickActionPill(
                          icon: Icons.confirmation_number_outlined,
                          label: 'My Tokens',
                          color: AppColors.primary,
                          bg: AppColors.primaryExtraLight,
                          onTap: () => Get.toNamed(AppRoutes.myTokens),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _quickActionPill(
                          icon: Icons.auto_awesome_outlined,
                          label: 'OPD Guide',
                          color: AppColors.indigo,
                          bg: AppColors.indigoBg,
                          onTap: () => Get.toNamed(AppRoutes.aiGuide),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // City Filter Chips
                  Obx(() => SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _patientVm.availableCities.map((city) {
                            final isSelected =
                                _patientVm.selectedCity.value == city;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: GestureDetector(
                                onTap: () {
                                  _searchController.clear();
                                  _patientVm.setCityFilter(city);
                                  setState(() {});
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.surface,
                                    borderRadius: BorderRadius.circular(22),
                                    boxShadow: isSelected
                                        ? AppColors.primaryShadow
                                        : AppColors.softShadow,
                                  ),
                                  child: Text(
                                    city,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      )),
                  const SizedBox(height: 22),

                  // Approved Hospitals Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Verified Hospitals',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      TextButton(
                        onPressed: () => _patientVm.refreshCatalog(),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          foregroundColor: AppColors.primary,
                        ),
                        child: const Text(
                          'Refresh',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Approved Hospitals List
                  Obx(() {
                    if (_patientVm.isLoading.value) {
                      return const TurnlyShimmerList(
                          itemCount: 4, itemHeight: 108);
                    }

                    if (_patientVm.hospitals.isEmpty) {
                      final query = _patientVm.currentSearchQuery.value.trim();
                      final emptyMsg = query.isNotEmpty
                          ? 'No verified hospitals found matching "$query"'
                          : 'No verified hospitals available in ${_patientVm.selectedCity.value}';

                      return TurnlyCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 32),
                        child: Column(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: const BoxDecoration(
                                color: AppColors.primaryExtraLight,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.local_hospital_outlined,
                                size: 28,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              emptyMsg,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: _patientVm.hospitals.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final hospital = _patientVm.hospitals[index];
                        return _buildHospitalCard(hospital);
                      },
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

  Widget _quickActionPill({
    required IconData icon,
    required String label,
    required Color color,
    required Color bg,
    required VoidCallback onTap,
  }) {
    return TurnlyCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      radius: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveTokenCard(Map<String, dynamic> token) {
    final info = TokenInfo(token);
    final isServing = info.phase == TokenPhase.serving;
    final tokenNumber = info.number;
    final doctorName = info.doctor;
    final room = token['room']?.toString() ?? '';
    final aheadCount = info.ahead ?? 0;
    final waitMin = info.waitMinutes ?? 15;

    return GestureDetector(
      onTap: () => Get.to(() => MyTokenView(token: token)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: isServing
              ? AppColors.servingGradient
              : AppColors.heroGradient,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: (isServing ? AppColors.success : AppColors.primary)
                  .withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'TOKEN',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.85),
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    '#$tokenNumber',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isServing
                              ? Icons.record_voice_over_rounded
                              : Icons.schedule_rounded,
                          size: 11,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isServing ? 'NOW SERVING · YOUR TURN' : 'LIVE QUEUE',
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    doctorName.startsWith('Dr.')
                        ? doctorName
                        : 'Dr. $doctorName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isServing
                        ? (room.isNotEmpty
                            ? 'Proceed to Room $room now'
                            : 'Proceed to doctor room now')
                        : '$aheadCount ahead · ~$waitMin min wait',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.arrow_forward_rounded,
                color: isServing ? AppColors.successDark : AppColors.primaryDark,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHospitalCard(Map<String, dynamic> hospital) {
    final name = hospital['name'] ?? 'Hospital';
    final city = hospital['city'] ?? '';
    final address = hospital['address'] ?? city;
    final timings = (hospital['opd_timings'] ?? '').toString().isNotEmpty
        ? hospital['opd_timings'].toString()
        : 'OPD 9AM-8PM';
    final facilityType =
        (hospital['hospital_type'] ?? hospital['type'] ?? 'Hospital')
            .toString();
    final doctorsCount = int.tryParse(
          (hospital['doctor_count'] ?? hospital['doctors_count'] ?? 0)
              .toString(),
        ) ??
        0;
    final bookingEnabled = hospital['booking_enabled'] != false;
    final rawDepts = hospital['department_names'];
    final deptNames = rawDepts is List
        ? rawDepts.map((e) => e.toString()).where((e) => e.isNotEmpty).take(3).toList()
        : <String>[];
    final hospitalId = int.tryParse(hospital['id']?.toString() ?? '0') ?? 0;

    final words = name.trim().split(RegExp(r'\s+'));
    final initials = words.length >= 2
        ? '${words[0][0]}${words[1][0]}'.toUpperCase()
        : name.substring(0, name.length >= 2 ? 2 : name.length).toUpperCase();

    return TurnlyCard(
      onTap: () {
        Get.to(() => HospitalDetailView(
              hospitalId: hospitalId,
              hospitalName: name,
            ));
      },
      padding: const EdgeInsets.all(16),
      radius: 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFE6F7F5), Color(0xFFCCF0EC)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                initials,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(
                      Icons.verified_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 13.5, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '$address${city.isNotEmpty ? ', $city' : ''}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _miniTag(facilityType, AppColors.successBg,
                        AppColors.successDark),
                    _miniTag(timings, AppColors.skyBlueBg, AppColors.skyBlue),
                    if (doctorsCount > 0)
                      _miniTag(
                        '$doctorsCount Doctor${doctorsCount == 1 ? '' : 's'}',
                        AppColors.indigoBg,
                        AppColors.indigo,
                      ),
                    if (!bookingEnabled)
                      _miniTag(
                        'Bookings Paused',
                        Colors.amber.shade50,
                        Colors.amber.shade900,
                      ),
                    ...deptNames.map(
                      (d) => _miniTag(
                        d,
                        AppColors.primaryExtraLight,
                        AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.primaryDark,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniTag(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
