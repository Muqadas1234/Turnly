import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';

class RegistrationRejectedView extends StatelessWidget {
  const RegistrationRejectedView({super.key});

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
        final reason = (hospital != null && hospital.rejectionReason.isNotEmpty)
            ? hospital.rejectionReason
            : 'The hospital license document is unclear. Please upload a clear, full-page copy of your license and resubmit.';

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
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const TurnlyStatusPill(
                    label: 'Status: Rejected',
                    bg: AppColors.rejectedBg,
                    textColor: AppColors.rejectedText,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Registration Not Approved',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "We couldn't approve $hospitalName yet. Update your details and resubmit.",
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
                            TurnlyCard(
                              padding: const EdgeInsets.all(18),
                              radius: 20,
                              borderColor:
                                  AppColors.error.withValues(alpha: 0.25),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'MESSAGE FROM ADMIN',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: AppColors.error,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    reason,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.5,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(height: 20),
                            CustomButton(
                              label: 'Edit & Resubmit Application',
                              icon: Icons.edit_note_rounded,
                              onPressed: () {
                                if (hospital != null) {
                                  vm.prefillFromHospital(hospital);
                                }
                                vm.isResubmitting.value = true;
                                vm.goToStep(1);
                                Get.toNamed(AppRoutes.registrationForm,
                                    arguments: {'step': 1});
                              },
                            ),
                            const SizedBox(height: 10),
                            CustomButton(
                              label: 'Contact Support',
                              backgroundColor: AppColors.surface,
                              textColor: AppColors.textPrimary,
                              onPressed: () {
                                Get.snackbar(
                                  'Turnly Support',
                                  'Contact support at support@turnly.pk',
                                  backgroundColor: AppColors.infoBg,
                                  colorText: AppColors.infoText,
                                );
                              },
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: authVm.logout,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.textSecondary,
                              ),
                              child: const Text(
                                'Log out',
                                style: TextStyle(
                                  fontSize: 14,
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
        );
      }),
    );
  }
}
