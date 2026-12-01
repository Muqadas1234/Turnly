import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/mobile_ui.dart';

class HospitalDetailView extends StatefulWidget {
  final int? hospitalId;
  final String? hospitalName;

  const HospitalDetailView({
    super.key,
    this.hospitalId,
    this.hospitalName,
  });

  @override
  State<HospitalDetailView> createState() => _HospitalDetailViewState();
}

class _HospitalDetailViewState extends State<HospitalDetailView> {
  final PatientViewModel _patientVm = Get.find<PatientViewModel>();

  int get _resolvedHospitalId {
    if (widget.hospitalId != null && widget.hospitalId! > 0) {
      return widget.hospitalId!;
    }
    if (Get.arguments is Map) {
      final args = Get.arguments as Map;
      final rawId = args['hospitalId'] ??
          args['hospital_id'] ??
          (args['hospital'] is Map ? (args['hospital'] as Map)['id'] : null);
      return int.tryParse(rawId?.toString() ?? '') ?? 0;
    }
    if (Get.arguments is int) {
      return Get.arguments as int;
    }
    return 0;
  }

  String get _resolvedHospitalName {
    if (widget.hospitalName != null && widget.hospitalName!.isNotEmpty) {
      return widget.hospitalName!;
    }
    if (Get.arguments is Map && Get.arguments['hospitalName'] != null) {
      return Get.arguments['hospitalName'].toString();
    }
    return 'Hospital';
  }

  @override
  void initState() {
    super.initState();
    _patientVm.fetchHospitalDetails(_resolvedHospitalId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Obx(() {
        if (_patientVm.isLoadingDetails.value) {
          return Column(
            children: [
              TurnlyHeroHeader(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
                child: Row(
                  children: [
                    TurnlyBackButton(dark: true, onTap: () => Get.back()),
                    const SizedBox(width: 14),
                    const Text(
                      'Hospital Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: TurnlyShimmerList(itemCount: 4, itemHeight: 98),
                ),
              ),
            ],
          );
        }

        if (_patientVm.currentHospital.value == null) {
          return Column(
            children: [
              TurnlyHeroHeader(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Row(
                  children: [
                    TurnlyBackButton(dark: true, onTap: () => Get.back()),
                    const SizedBox(width: 14),
                    const Text(
                      'Hospital Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: TurnlyCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.local_hospital_outlined,
                              size: 40, color: AppColors.textHint),
                          const SizedBox(height: 12),
                          Text(
                            _patientVm.errorMessage.value.isEmpty
                                ? 'Hospital details are unavailable.'
                                : _patientVm.errorMessage.value,
                            textAlign: TextAlign.center,
                            style:
                                const TextStyle(color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _resolvedHospitalId > 0
                                ? () => _patientVm
                                    .fetchHospitalDetails(_resolvedHospitalId)
                                : () => Get.back(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                            child: Text(_resolvedHospitalId > 0
                                ? 'Try again'
                                : 'Go back'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        final hospital = _patientVm.currentHospital.value ?? {};
        final name = hospital['name'] ?? _resolvedHospitalName;
        final address = hospital['address'] ?? '';
        final city = hospital['city'] ?? '';
        final timings = hospital['opd_timings'] ?? '9:00 AM - 8:00 PM';
        final doctorsCount = _patientVm.doctors.length;

        final words = name.trim().split(RegExp(r'\s+'));
        final initials = words.length >= 2
            ? '${words[0][0]}${words[1][0]}'.toUpperCase()
            : name.substring(0, name.length >= 2 ? 2 : name.length).toUpperCase();

        final depts = _patientVm.departments;
        final filteredDoctors = _patientVm.filteredDoctors;
        final selectedDocId = _patientVm.selectedDoctor.value?['id'];

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: TurnlyHeroHeader(
                bottomRadius: 28,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TurnlyBackButton(dark: true, onTap: () => Get.back()),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Hospital Details',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.verified_rounded,
                                  size: 13, color: Colors.white),
                              SizedBox(width: 4),
                              Text(
                                'Verified',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Center(
                            child: Text(
                              initials,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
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
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.location_on_outlined,
                                      size: 14,
                                      color:
                                          Colors.white.withValues(alpha: 0.85)),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '$address${city.isNotEmpty ? ', $city' : ''}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Colors.white
                                            .withValues(alpha: 0.88),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _heroMetric(
                                Icons.access_time_rounded, timings, 'OPD Hours'),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          Expanded(
                            child: _heroMetric(Icons.medical_services_outlined,
                                '$doctorsCount Doctors', 'Available'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const Text(
                    'Departments',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (depts.isEmpty)
                    const Text(
                      'No departments listed yet.',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13),
                    )
                  else
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: depts.map((d) {
                          final isSelected =
                              _patientVm.selectedDepartmentId.value == d['id'];
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () => _patientVm.selectDepartment(d['id']),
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
                                  d['name'] ?? '',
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
                    ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Doctors in ${_getCurrentDeptName()}',
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: doctorsCount == 0
                            ? null
                            : () => Get.toNamed(
                                  AppRoutes.doctorList,
                                  arguments: {
                                    'hospitalId': _resolvedHospitalId,
                                    'hospital': hospital,
                                  },
                                ),
                        child: const Text(
                          'View all',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (filteredDoctors.isEmpty)
                    const TurnlyCard(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'No available doctors in this department.',
                          style: TextStyle(
                              fontSize: 13.5, color: AppColors.textSecondary),
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: filteredDoctors.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final doc = filteredDoctors[index];
                        return _buildDoctorCard(doc, selectedDocId);
                      },
                    ),
                ]),
              ),
            ),
          ],
        );
      }),
      bottomNavigationBar: Obx(() {
        final doc = _patientVm.selectedDoctor.value;
        if (doc == null) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: AppColors.navShadow,
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppColors.primaryShadow,
                ),
                child: ElevatedButton(
                  onPressed: () {
                    Get.toNamed(
                      AppRoutes.booking,
                      arguments: {
                        'doctor': doc,
                        'hospital': _patientVm.currentHospital.value,
                        'hospitalId': _resolvedHospitalId,
                      },
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(
                    'Book with ${doc['name'] ?? 'Doctor'}',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _heroMetric(IconData icon, String title, String subtitle) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 17, color: Colors.white),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 10.5,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getCurrentDeptName() {
    final deptId = _patientVm.selectedDepartmentId.value;
    final dept =
        _patientVm.departments.firstWhereOrNull((d) => d['id'] == deptId);
    return dept != null ? dept['name'] : 'Department';
  }

  Widget _buildDoctorCard(Map<String, dynamic> doc, dynamic selectedDocId) {
    final name = doc['name'] ?? 'Doctor';
    final spec = doc['specialization'] ?? 'Specialist';
    final exp = int.tryParse(doc['experience_years']?.toString() ?? '0') ?? 0;

    final rawHours = doc['availability_hours']?.toString();
    final scheduleDays = doc['schedule_days'];
    final scheduleFrom = doc['schedule_from'];
    final scheduleTo = doc['schedule_to'];

    String hours = 'Mon - Sat · 09:00 - 17:00';
    if (rawHours != null &&
        rawHours.trim().isNotEmpty &&
        rawHours != 'Schedule not set') {
      hours = rawHours;
    } else if (scheduleFrom != null && scheduleTo != null) {
      final daysText = (scheduleDays is List && scheduleDays.isNotEmpty)
          ? (scheduleDays.length >= 6 ? 'Mon - Sat' : scheduleDays.join(', '))
          : 'Mon - Sat';
      hours = '$daysText · $scheduleFrom - $scheduleTo';
    }

    final isAvailable = doc['is_available'] != false;
    final isSelected = selectedDocId != null && selectedDocId == doc['id'];

    final docWords = name.trim().split(RegExp(r'\s+'));
    final initials = docWords.length >= 2
        ? '${docWords[0][0]}${docWords[1][0]}'.toUpperCase()
        : name.substring(0, name.length >= 2 ? 2 : name.length).toUpperCase();

    return TurnlyCard(
      onTap: () => _patientVm.selectDoctor(doc),
      padding: const EdgeInsets.all(15),
      radius: 20,
      borderColor: isSelected ? AppColors.primary : null,
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isAvailable
                  ? AppColors.primaryExtraLight
                  : AppColors.subtleBorder,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                initials,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: isAvailable
                      ? AppColors.primaryDark
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  exp > 0 ? '$spec · $exp yrs exp' : spec,
                  style: const TextStyle(
                      fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded,
                        size: 12, color: AppColors.skyBlue),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        hours,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.skyBlue,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TurnlyStatusPill(
                label: isAvailable ? 'Available' : 'Off Duty',
                bg: isAvailable
                    ? AppColors.successBg
                    : AppColors.subtleBorder,
                textColor: isAvailable
                    ? AppColors.successDark
                    : AppColors.textSecondary,
                showDot: isAvailable,
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: isAvailable
                    ? () {
                        _patientVm.selectDoctor(doc);
                        Get.toNamed(
                          AppRoutes.booking,
                          arguments: {
                            'doctor': doc,
                            'hospital': _patientVm.currentHospital.value,
                            'hospitalId': _resolvedHospitalId,
                          },
                        );
                      }
                    : null,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                  decoration: BoxDecoration(
                    gradient: (isSelected || isAvailable)
                        ? AppColors.primaryGradient
                        : null,
                    color: isAvailable ? null : AppColors.border,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Book',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isAvailable
                          ? Colors.white
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
