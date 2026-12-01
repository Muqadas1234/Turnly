import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';

class HospitalSuspendedView extends StatelessWidget {
  const HospitalSuspendedView({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = Get.find<ManagerViewModel>();
    final authVm = Get.find<AuthViewModel>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Obx(() {
        final hospital = vm.currentHospital.value;
        final hospitalName = (hospital != null && hospital.name.isNotEmpty)
            ? hospital.name
            : 'City General Hospital';

        return Column(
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
                      Icons.block_rounded,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const TurnlyStatusPill(
                    label: 'Status: Suspended',
                    bg: AppColors.suspendedBg,
                    textColor: AppColors.suspendedText,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Hospital Suspended',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'The Turnly admin team has temporarily suspended $hospitalName.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                          minHeight: constraints.maxHeight - 40),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            const TurnlyCard(
                              color: AppColors.suspendedBg,
                              borderColor: AppColors.suspendedBorder,
                              padding: EdgeInsets.all(18),
                              radius: 20,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'What this means',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.suspendedText,
                                    ),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Your hospital is hidden from patients and queues are paused. Existing tokens are preserved until the suspension is lifted.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 1.45,
                                      color: AppColors.suspendedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(height: 20),
                            CustomButton(
                              label: 'Contact Support',
                              icon: Icons.headset_mic_outlined,
                              onPressed: () {
                                Get.snackbar(
                                  'Turnly Support',
                                  'Contact support at support@turnly.pk',
                                  backgroundColor: AppColors.infoBg,
                                  colorText: AppColors.infoText,
                                );
                              },
                            ),
                            const SizedBox(height: 10),
                            CustomButton(
                              label: 'Log out',
                              backgroundColor: AppColors.surface,
                              textColor: AppColors.textPrimary,
                              onPressed: authVm.logout,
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
        );
      }),
    );
  }
}
