import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';

class PendingApprovalView extends StatefulWidget {
  const PendingApprovalView({super.key});

  @override
  State<PendingApprovalView> createState() => _PendingApprovalViewState();
}

class _PendingApprovalViewState extends State<PendingApprovalView> {
  final vm = Get.find<ManagerViewModel>();

  @override
  void initState() {
    super.initState();
    vm.startStatusPolling();
  }

  @override
  void dispose() {
    vm.stopStatusPolling();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 28,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.access_time_rounded,
                    size: 36,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                const TurnlyStatusPill(
                  label: 'Status: Pending Review',
                  bg: AppColors.suspendedBg,
                  textColor: AppColors.suspendedText,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Registration Submitted',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Obx(() {
                  final hospitalName =
                      vm.currentHospital.value?.name.isNotEmpty == true
                          ? vm.currentHospital.value!.name
                          : vm.hospitalNameC.text.trim().isNotEmpty
                              ? vm.hospitalNameC.text.trim()
                              : 'your hospital';
                  return Text(
                    "Turnly admin is reviewing $hospitalName. You'll be redirected automatically once approved.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  );
                }),
              ],
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight - 40),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          TurnlyCard(
                            padding: const EdgeInsets.all(18),
                            radius: 20,
                            child: Column(
                              children: [
                                _buildTimelineStep(
                                  title: 'Registration submitted',
                                  subtitle: 'Documents uploaded successfully',
                                  state: _StepState.completed,
                                  showLine: true,
                                ),
                                _buildTimelineStep(
                                  title: 'Admin verification',
                                  subtitle:
                                      'In progress · usually within 24 hours',
                                  state: _StepState.active,
                                  showLine: true,
                                ),
                                _buildTimelineStep(
                                  title: 'Hospital goes live',
                                  subtitle: 'Patients can book OPD tokens',
                                  state: _StepState.upcoming,
                                  showLine: false,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          TurnlyCard(
                            padding: const EdgeInsets.all(16),
                            radius: 18,
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryExtraLight,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.mail_outline_rounded,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Need help?',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'support@turnly.pk · +92 21 111 000 111',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(height: 20),
                          Obx(() => CustomButton(
                                label: 'Refresh Status',
                                isLoading: vm.isLoading.value,
                                onPressed: () =>
                                    vm.loadMyHospital(routeByStatus: true),
                              )),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () {
                              vm.stopStatusPolling();
                              Get.find<AuthViewModel>().logout();
                            },
                            icon: const Icon(Icons.logout_rounded,
                                size: 17, color: AppColors.textSecondary),
                            label: const Text(
                              'Log out',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineStep({
    required String title,
    required String subtitle,
    required _StepState state,
    required bool showLine,
  }) {
    Color circleColor;
    Widget? icon;

    switch (state) {
      case _StepState.completed:
        circleColor = AppColors.primary;
        icon = const Icon(Icons.check_rounded, color: Colors.white, size: 14);
        break;
      case _StepState.active:
        circleColor = AppColors.warningBg;
        icon = const Icon(Icons.circle, color: AppColors.warning, size: 10);
        break;
      case _StepState.upcoming:
        circleColor = AppColors.border;
        icon = null;
        break;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: circleColor,
                  shape: BoxShape.circle,
                ),
                child: icon,
              ),
              if (showLine)
                Expanded(
                  child: Container(
                    width: 2,
                    color: state == _StepState.completed
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showLine ? 18 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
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
}

enum _StepState { completed, active, upcoming }
