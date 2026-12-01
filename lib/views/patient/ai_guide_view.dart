import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../widgets/mobile_ui.dart';

/// Static in-app patient OPD guide.
class AiGuideView extends StatelessWidget {
  const AiGuideView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 26,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Row(
              children: [
                TurnlyBackButton(dark: true, onTap: () => Get.back()),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Patient OPD Guide',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'How Turnly digital tokens work',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const TurnlyCard(
                  color: AppColors.infoBg,
                  borderColor: AppColors.infoBorder,
                  padding: EdgeInsets.all(16),
                  radius: 18,
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: AppColors.infoText, size: 22),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Follow these 4 simple steps to book an OPD token and track your turn live without waiting in lines.',
                          style: TextStyle(
                              color: AppColors.infoText,
                              fontSize: 13,
                              height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                TurnlyCard(
                  padding: const EdgeInsets.all(18),
                  radius: 20,
                  child: Column(
                    children: [
                      _step(1, 'Choose a hospital',
                          'Browse verified hospitals on the Home tab and open a hospital to view its departments.'),
                      _step(2, 'Select a doctor',
                          'Choose a department, review available doctors and continue to booking.'),
                      _step(3, 'Book a token',
                          'Choose an appointment date. For a family member, save them under Family Members first.'),
                      _step(4, 'Track your turn live',
                          'Open My Tokens to watch live queue numbers and arrive just on time.',
                          isLast: true),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _action('Browse hospitals', Icons.local_hospital_outlined,
                    () => Get.offAllNamed(AppRoutes.home)),
                const SizedBox(height: 10),
                _action('My tokens', Icons.confirmation_number_outlined,
                    () => Get.toNamed(AppRoutes.myTokens)),
                const SizedBox(height: 10),
                _action('Family members', Icons.people_outline_rounded,
                    () => Get.toNamed(AppRoutes.familyMembers)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _step(int number, String title, String description,
          {bool isLast = false}) =>
      Padding(
        padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: AppColors.primaryExtraLight,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '$number',
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: const TextStyle(
                      height: 1.4,
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _action(String label, IconData icon, VoidCallback onTap) => TurnlyCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        radius: 16,
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primaryExtraLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 19, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      );
}
