import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';
import 'doctor_management_view.dart';
import 'leave_holidays_view.dart';
import 'manager_settings_view.dart';

/// Step 8: Redesigned Manager Portal Dashboard & 5-Tab Bottom Navigation Shell.
/// Tabs: Home | Doctors | Leave | Queue | Settings
class ManagerDashboardView extends StatefulWidget {
  const ManagerDashboardView({super.key});

  @override
  State<ManagerDashboardView> createState() => _ManagerDashboardViewState();
}

class _ManagerDashboardViewState extends State<ManagerDashboardView> {
  int _tabIndex = 0;

  ManagerViewModel get _vm => Get.isRegistered<ManagerViewModel>()
      ? Get.find<ManagerViewModel>()
      : Get.put(ManagerViewModel(), permanent: true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshAll());
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _vm.loadMyHospital(routeByStatus: false),
      _vm.loadDashboardSummary(),
      _vm.fetchDashboard(),
      _vm.loadDoctors(),
      _vm.loadDepartments(),
    ]);
  }

  Uint8List? _decodeLogo(String raw) {
    if (raw.isEmpty || !raw.contains(',')) return null;
    try {
      return base64Decode(raw.split(',').last);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildHomeTab(),
          const DoctorManagementView(embedded: true),
          const LeaveHolidaysView(embedded: true),
          _buildQueueTab(),
          const ManagerSettingsView(embedded: true),
        ],
      ),
      bottomNavigationBar: TurnlyBottomNav(
        currentIndex: _tabIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        items: const [
          TurnlyNavItem(
            label: 'Home',
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
          ),
          TurnlyNavItem(
            label: 'Doctors',
            icon: Icons.medical_services_outlined,
            activeIcon: Icons.medical_services_rounded,
          ),
          TurnlyNavItem(
            label: 'Leave',
            icon: Icons.event_busy_outlined,
            activeIcon: Icons.event_busy_rounded,
          ),
          TurnlyNavItem(
            label: 'Queue',
            icon: Icons.assignment_outlined,
            activeIcon: Icons.assignment_rounded,
          ),
          TurnlyNavItem(
            label: 'Settings',
            icon: Icons.settings_outlined,
            activeIcon: Icons.settings_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    return Obx(() {
      final hospital = _vm.currentHospital.value;
      final isInitialLoad = _vm.isLoading.value && hospital == null;
      final totalDocs = _vm.totalDoctors.value > 0
          ? _vm.totalDoctors.value
          : _vm.doctors.length;
      final totalDepts = _vm.totalDepartments.value > 0
          ? _vm.totalDepartments.value
          : _vm.departments.length;
      final todayTokens = _vm.summaryTodaysTokens.value > 0
          ? _vm.summaryTodaysTokens.value
          : _vm.tokensToday.value;
      final onLeaveToday = _vm.doctorsOnLeaveToday.value;
      final warnings = _vm.doctorWarnings.toList();

      if (isInitialLoad) {
        return const Column(
          children: [
            TurnlyHeroHeader(
              bottomRadius: 26,
              padding: EdgeInsets.fromLTRB(20, 14, 20, 22),
              child: Text(
                'Manager Portal',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: TurnlyShimmerList(itemCount: 4),
              ),
            ),
          ],
        );
      }

      final logoBytes = _decodeLogo(hospital?.logoUrl ?? '');

      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refreshAll,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: TurnlyHeroHeader(
                bottomRadius: 28,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: logoBytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.memory(logoBytes, fit: BoxFit.cover),
                            )
                          : const Icon(
                              Icons.local_hospital_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hospital?.name.isNotEmpty == true
                                ? hospital!.name
                                : 'Your Hospital',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hospital?.city.isNotEmpty == true
                                ? '${hospital!.city} • Manager Portal'
                                : 'Manager Portal',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _refreshAll,
                      icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (warnings.isNotEmpty) ...[
                    const Text(
                      'Action Needed',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...warnings.map(
                      (w) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: () => setState(() => _tabIndex = 1),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.amber.shade300),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.amber.shade900,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    (w['message'] ?? 'Complete doctor details')
                                        .toString(),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.amber.shade900,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],

                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.55,
                    children: [
                      _MetricTile(
                        title: 'Total Doctors',
                        value: '$totalDocs',
                        icon: Icons.medical_services_outlined,
                        color: AppColors.primary,
                        bg: AppColors.primaryExtraLight,
                        onTap: () => setState(() => _tabIndex = 1),
                      ),
                      _MetricTile(
                        title: 'Departments',
                        value: '$totalDepts',
                        icon: Icons.layers_outlined,
                        color: AppColors.indigo,
                        bg: AppColors.indigoBg,
                        onTap: () => setState(() => _tabIndex = 1),
                      ),
                      _MetricTile(
                        title: "Today's Tokens",
                        value: '$todayTokens',
                        icon: Icons.confirmation_number_outlined,
                        color: AppColors.successDark,
                        bg: AppColors.successBg,
                        onTap: () => Get.toNamed(AppRoutes.queueControl),
                      ),
                      _MetricTile(
                        title: 'On Leave Today',
                        value: '$onLeaveToday',
                        icon: Icons.event_busy_outlined,
                        color: AppColors.warning,
                        bg: AppColors.warningBg,
                        onTap: () => setState(() => _tabIndex = 2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Quick Actions',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickButton(
                          icon: Icons.person_add_alt_1_rounded,
                          label: '+ Add Doctor',
                          onTap: () => setState(() => _tabIndex = 1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickButton(
                          icon: Icons.local_hospital_outlined,
                          label: 'Hospital Info',
                          onTap: () => Get.toNamed(AppRoutes.setupWizard),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickButton(
                          icon: Icons.event_busy_rounded,
                          label: 'Mark Leave',
                          onTap: () => setState(() => _tabIndex = 2),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickButton(
                          icon: Icons.assignment_turned_in_outlined,
                          label: 'Live Queue',
                          onTap: () => Get.toNamed(AppRoutes.queueControl),
                        ),
                      ),
                    ],
                  ),
                  if (totalDocs == 0) ...[
                    const SizedBox(height: 20),
                    TurnlyCard(
                      child: Column(
                        children: [
                          const Text(
                            'Ready to receive patient bookings?',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Add your doctors with fees and timings so patients can book tokens.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          CustomButton(
                            label: 'Start Hospital & Doctor Setup',
                            onPressed: () => Get.toNamed(AppRoutes.setupWizard),
                            icon: Icons.arrow_forward_rounded,
                          ),
                        ],
                      ),
                    ),
                  ],
                ]),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildQueueTab() {
    return Obx(() {
      final queues = _vm.todayQueues.toList();
      final tokensIssued = _vm.tokensToday.value;
      final inQueue = _vm.inQueueNow.value;
      final served = _vm.patientsServed.value;

      return Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 24,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live OPD Queue',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'Monitor waiting patients & call next',
                        style: TextStyle(fontSize: 12.5, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Get.toNamed(AppRoutes.queueControl),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primaryDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Open Control'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                TurnlyCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _QueueCounter(label: 'Issued', value: '$tokensIssued'),
                      _QueueCounter(label: 'Waiting', value: '$inQueue'),
                      _QueueCounter(label: 'Served', value: '$served'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                CustomButton(
                  label: 'Manage Live Token Queue',
                  onPressed: () => Get.toNamed(AppRoutes.queueControl),
                  icon: Icons.play_arrow_rounded,
                ),
                const SizedBox(height: 16),
                if (queues.isNotEmpty)
                  ...queues.map(
                    (q) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TurnlyCard(
                        onTap: () => Get.toNamed(AppRoutes.queueControl),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: AppColors.primaryExtraLight,
                              child: Icon(
                                Icons.person_outline_rounded,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Dr. ${q['name'] ?? q['doctor_name'] ?? 'Doctor'}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Waiting: ${q['in_queue'] ?? q['waiting'] ?? 0} • Served: ${q['served'] ?? 0}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _MetricTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _MetricTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TurnlyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      radius: 18,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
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
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TurnlyCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      radius: 16,
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QueueCounter extends StatelessWidget {
  final String label;
  final String value;

  const _QueueCounter({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
