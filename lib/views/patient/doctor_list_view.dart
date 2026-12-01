import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/mobile_ui.dart';

/// Doctor directory for a selected hospital. Expects {hospitalId, hospital}.
class DoctorListView extends StatefulWidget {
  const DoctorListView({super.key});

  @override
  State<DoctorListView> createState() => _DoctorListViewState();
}

class _DoctorListViewState extends State<DoctorListView> {
  late final PatientViewModel vm;
  late final int hospitalId;
  late final Map<String, dynamic> hospital;
  final TextEditingController _searchC = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchC.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    vm = Get.isRegistered<PatientViewModel>()
        ? Get.find<PatientViewModel>()
        : Get.put(PatientViewModel());

    final args = Get.arguments;
    final data =
        args is Map ? Map<String, dynamic>.from(args) : <String, dynamic>{};
    hospital = data['hospital'] is Map
        ? Map<String, dynamic>.from(data['hospital'] as Map)
        : <String, dynamic>{};
    hospitalId = int.tryParse(
          (data['hospitalId'] ?? data['hospital_id'] ?? hospital['id'] ?? '')
              .toString(),
        ) ??
        0;

    if (hospitalId > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        vm.fetchHospitalDetails(hospitalId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 24,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Row(
              children: [
                TurnlyBackButton(dark: true, onTap: () => Get.back()),
                const SizedBox(width: 12),
                Expanded(
                  child: Obx(() => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vm.currentHospital.value?['name']?.toString() ??
                                hospital['name']?.toString() ??
                                'Doctors',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Select a doctor to book token',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      )),
                ),
              ],
            ),
          ),
          Expanded(
            child: hospitalId <= 0
                ? const Center(
                    child: Text(
                      'Hospital information is missing. Go back and select a hospital.',
                    ),
                  )
                : Obx(() {
                    if (vm.isLoadingDetails.value) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: TurnlyShimmerList(itemCount: 5, itemHeight: 90),
                      );
                    }
                    if (vm.errorMessage.value.isNotEmpty && vm.doctors.isEmpty) {
                      return _MessageState(
                        message: vm.errorMessage.value,
                        onRetry: () => vm.fetchHospitalDetails(hospitalId),
                      );
                    }
                    final displayedDoctors = vm.filteredDoctors.where((doc) {
                      if (_query.isEmpty) return true;
                      final n = (doc['name'] ?? '').toString().toLowerCase();
                      final dep = (doc['department_name'] ?? '').toString().toLowerCase();
                      final sp = (doc['specialization'] ?? '').toString().toLowerCase();
                      return n.contains(_query) || dep.contains(_query) || sp.contains(_query);
                    }).toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                          child: TextField(
                            controller: _searchC,
                            onChanged: (v) =>
                                setState(() => _query = v.trim().toLowerCase()),
                            decoration: InputDecoration(
                              hintText: 'Search doctor, specialty, or department...',
                              hintStyle: const TextStyle(
                                color: AppColors.textHint,
                                fontSize: 13.5,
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
                              fillColor: AppColors.surface,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                    color: AppColors.subtleBorder),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                    color: AppColors.primary, width: 1.5),
                              ),
                            ),
                          ),
                        ),
                        if (vm.departments.isNotEmpty)
                          SizedBox(
                            height: 62,
                            child: ListView(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 12),
                              scrollDirection: Axis.horizontal,
                              children: [
                                _deptChip(
                                  'All',
                                  vm.selectedDepartmentId.value == null,
                                  () => vm.selectDepartment(null),
                                ),
                                const SizedBox(width: 8),
                                ...vm.departments.map((department) {
                                  final id = int.tryParse(
                                    (department['id'] ??
                                            department['department_id'] ??
                                            '')
                                        .toString(),
                                  );
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: _deptChip(
                                      department['name']?.toString() ??
                                          'Department',
                                      vm.selectedDepartmentId.value == id,
                                      () => vm.selectDepartment(id),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
                          child: Text(
                            '${displayedDoctors.length} doctor${displayedDoctors.length == 1 ? '' : 's'} available',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Expanded(
                          child: displayedDoctors.isEmpty
                              ? const Center(
                                  child: Text(
                                      'No doctors found for this filter.'))
                              : ListView.separated(
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 0, 20, 24),
                                  itemCount: displayedDoctors.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, index) {
                                    final doctor = displayedDoctors[index];
                                    final fee = int.tryParse(
                                            (doctor['fee'] ?? 0).toString()) ??
                                        0;
                                    final qual =
                                        (doctor['qualification'] ?? '')
                                            .toString();
                                    final available =
                                        doctor['is_available'] != false;
                                    final selected =
                                        vm.selectedDoctor.value?['id'] ==
                                            doctor['id'];
                                    return TurnlyCard(
                                      onTap: available
                                          ? () => vm.selectDoctor(doctor)
                                          : null,
                                      padding: const EdgeInsets.all(14),
                                      radius: 18,
                                      borderColor:
                                          selected ? AppColors.primary : null,
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 48,
                                            height: 48,
                                            decoration: BoxDecoration(
                                              color:
                                                  AppColors.primaryExtraLight,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            child: const Icon(
                                              Icons.medical_services_outlined,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  doctor['name']?.toString() ??
                                                      'Doctor',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 15,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  [
                                                    if ((doctor['department_name'] ?? '')
                                                        .toString()
                                                        .isNotEmpty)
                                                      doctor['department_name']
                                                          .toString(),
                                                    if (qual.isNotEmpty)
                                                      qual
                                                    else
                                                      doctor['specialization']
                                                              ?.toString() ??
                                                          'Specialist',
                                                    if (doctor[
                                                            'experience_years'] !=
                                                        null)
                                                      '${doctor['experience_years']} yrs',
                                                  ].join(' · '),
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Wrap(
                                                  spacing: 6,
                                                  runSpacing: 4,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
                                                  children: [
                                                    if (fee > 0)
                                                      TurnlyStatusPill(
                                                        label: 'Rs. $fee',
                                                        bg: AppColors
                                                            .primaryExtraLight,
                                                        textColor: AppColors
                                                            .primaryDark,
                                                      ),
                                                    if (doctor[
                                                            'availability_hours'] !=
                                                        null)
                                                      Text(
                                                        doctor['availability_hours']
                                                            .toString(),
                                                        style: const TextStyle(
                                                          fontSize: 11.5,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color:
                                                              AppColors.skyBlue,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          Icon(
                                            selected
                                                ? Icons.check_circle_rounded
                                                : Icons.chevron_right_rounded,
                                            color: selected
                                                ? AppColors.primary
                                                : AppColors.textHint,
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  }),
          ),
        ],
      ),
      bottomNavigationBar: Obx(() {
        final doctor = vm.selectedDoctor.value;
        if (doctor == null) return const SizedBox.shrink();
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
                  onPressed: () => Get.toNamed(
                    AppRoutes.booking,
                    arguments: {
                      'doctor': doctor,
                      'hospital': vm.currentHospital.value ?? hospital,
                      'hospitalId': hospitalId,
                    },
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text(
                    'Continue to Booking',
                    style: TextStyle(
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

  Widget _deptChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: selected ? AppColors.primaryShadow : AppColors.softShadow,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _MessageState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      );
}
