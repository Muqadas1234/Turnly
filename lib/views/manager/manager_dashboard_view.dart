import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/mobile_ui.dart';

class ManagerDashboardView extends StatefulWidget {
  const ManagerDashboardView({super.key});

  @override
  State<ManagerDashboardView> createState() => _ManagerDashboardViewState();
}

class _ManagerDashboardViewState extends State<ManagerDashboardView> {
  ManagerViewModel get vm => Get.find<ManagerViewModel>();

  @override
  void initState() {
    super.initState();
    vm.loadMyHospital(routeByStatus: false);
    vm.fetchDashboard();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Obx(() {
        if (vm.isLoading.value && vm.currentHospital.value == null) {
          return const Column(
            children: [
              TurnlyHeroHeader(
                bottomRadius: 28,
                padding: EdgeInsets.fromLTRB(20, 12, 20, 22),
                child: Text(
                  'Hospital Manager',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: TurnlyShimmerList(itemCount: 4, itemHeight: 90),
                ),
              ),
            ],
          );
        }

        final hospital = vm.currentHospital.value;
        final status = hospital?.status ?? 'pending';
        final isPending = status == 'pending';

        return RefreshIndicator(
          onRefresh: () async {
            await vm.loadMyHospital(routeByStatus: false);
            await vm.fetchDashboard();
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
                          const Expanded(
                            child: Text(
                              'Manager Portal',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          Material(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: vm.fetchDashboard,
                              child: const SizedBox(
                                width: 42,
                                height: 42,
                                child: Icon(
                                  Icons.refresh_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.local_hospital_rounded,
                                color: AppColors.primaryDark,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    hospital?.name ?? 'Your Hospital',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    hospital?.city.isNotEmpty == true
                                        ? '${hospital!.city} · ${hospital.opdTimings}'
                                        : 'OPD Management',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            TurnlyStatusPill(
                              label: isPending ? 'Pending' : 'Approved',
                              bg: isPending
                                  ? AppColors.suspendedBg
                                  : Colors.white,
                              textColor: isPending
                                  ? AppColors.suspendedText
                                  : AppColors.primaryDark,
                              showDot: !isPending,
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Today at a glance',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: vm.fetchDashboard,
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text(
                            'Refresh',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.95,
                      children: [
                        _metricTile(
                          'Tokens today',
                          vm.tokensToday.value.toString(),
                          Icons.confirmation_number_outlined,
                          AppColors.primary,
                          AppColors.primaryExtraLight,
                        ),
                        _metricTile(
                          'In queue',
                          vm.inQueueNow.value.toString(),
                          Icons.groups_outlined,
                          AppColors.warning,
                          AppColors.warningBg,
                        ),
                        _metricTile(
                          'Patients served',
                          vm.patientsServed.value.toString(),
                          Icons.check_circle_outline_rounded,
                          AppColors.successDark,
                          AppColors.successBg,
                        ),
                        _metricTile(
                          'Avg. consult.',
                          '${vm.avgConsultationMins.value} min',
                          Icons.timer_outlined,
                          AppColors.skyBlue,
                          AppColors.skyBlueBg,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Hospital Controls',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildActionTile(
                      icon: Icons.assignment_turned_in_outlined,
                      iconColor: AppColors.primary,
                      iconBg: AppColors.primaryExtraLight,
                      title: 'Queue Control',
                      subtitle: 'Call next patient & manage live OPD tokens',
                      onTap: () => Get.toNamed(AppRoutes.queueControl),
                    ),
                    const SizedBox(height: 12),
                    _buildActionTile(
                      icon: Icons.layers_outlined,
                      iconColor: AppColors.indigo,
                      iconBg: AppColors.indigoBg,
                      title: 'Departments',
                      subtitle: 'Manage hospital departments & token limits',
                      onTap: () => Get.toNamed(AppRoutes.manageDepartments),
                    ),
                    const SizedBox(height: 12),
                    _buildActionTile(
                      icon: Icons.medical_services_outlined,
                      iconColor: AppColors.skyBlue,
                      iconBg: AppColors.skyBlueBg,
                      title: 'Doctors',
                      subtitle: 'Add & manage doctors across departments',
                      onTap: () => Get.toNamed(AppRoutes.doctorManagement),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        );
      }),
      bottomNavigationBar: TurnlyBottomNav(
        currentIndex: 0,
        onTap: (index) {
          if (index == 1) Get.toNamed(AppRoutes.queueControl);
          if (index == 2) Get.toNamed(AppRoutes.doctorManagement);
          if (index == 3) Get.toNamed(AppRoutes.profile);
        },
        items: const [
          TurnlyNavItem(
            label: 'Dashboard',
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
          ),
          TurnlyNavItem(
            label: 'Queue',
            icon: Icons.assignment_outlined,
            activeIcon: Icons.assignment_rounded,
          ),
          TurnlyNavItem(
            label: 'Doctors',
            icon: Icons.medical_services_outlined,
            activeIcon: Icons.medical_services_rounded,
          ),
          TurnlyNavItem(
            label: 'Profile',
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
          ),
        ],
      ),
    );
  }

  Widget _metricTile(
    String title,
    String value,
    IconData icon,
    Color iconColor,
    Color iconBg,
  ) {
    return TurnlyCard(
      padding: const EdgeInsets.all(14),
      radius: 18,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return TurnlyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      radius: 20,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 32,
            height: 32,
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
}
