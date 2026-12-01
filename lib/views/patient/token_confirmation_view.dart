import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';

class TokenConfirmationView extends StatefulWidget {
  const TokenConfirmationView({super.key});

  @override
  State<TokenConfirmationView> createState() => _TokenConfirmationViewState();
}

class _TokenConfirmationViewState extends State<TokenConfirmationView> {
  late final PatientViewModel vm;

  @override
  void initState() {
    super.initState();
    vm = Get.find<PatientViewModel>();
    vm.fetchActiveToken();
  }

  String _firstValue(Map<String, dynamic> token, List<String> keys,
      {String fallback = '—'}) {
    for (final key in keys) {
      final value = token[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Obx(() {
        final token = vm.activeToken.value;
        if (vm.isLoadingTokens.value && token == null) {
          return const Center(
              child: CircularProgressIndicator(color: AppColors.primary));
        }
        if (token == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: TurnlyCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 48, color: AppColors.textSecondary),
                    const SizedBox(height: 12),
                    const Text(
                      'Your booking request was sent, but the active token details could not be loaded.',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(color: AppColors.textSecondary, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                        onPressed: vm.fetchActiveToken,
                        child: const Text('Try again')),
                  ],
                ),
              ),
            ),
          );
        }

        final tokenNumber =
            _firstValue(token, ['token_number', 'tokenNumber', 'number']);
        final doctor = _firstValue(token, ['doctor_name', 'doctorName'],
            fallback: 'Assigned doctor');
        final hospital = _firstValue(token, ['hospital_name', 'hospitalName'],
            fallback: 'Selected hospital');
        final date = _firstValue(
            token, ['booking_date', 'date', 'appointment_date']);
        final status = _firstValue(token, ['status'], fallback: 'Booked');

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    gradient: AppColors.servingGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.success.withValues(alpha: 0.28),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: Colors.white, size: 46),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Token Confirmed!',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Track your live queue number from home before leaving.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 13.5, height: 1.4),
                ),
                const SizedBox(height: 24),

                // Digital Queue Pass Card
                TurnlyCard(
                  padding: EdgeInsets.zero,
                  radius: 24,
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 22),
                        decoration: const BoxDecoration(
                          gradient: AppColors.heroGradient,
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(24)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'DIGITAL QUEUE PASS',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '#$tokenNumber',
                              style: const TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            _detailRow('Doctor', doctor),
                            _detailRow('Hospital', hospital),
                            _detailRow('Date', date),
                            _detailRow('Status', status.toUpperCase(),
                                highlight: true),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                CustomButton(
                  label: 'Track My Tokens',
                  icon: Icons.confirmation_number_outlined,
                  onPressed: () => Get.toNamed(AppRoutes.myTokens),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Get.offAllNamed(AppRoutes.home),
                  child: const Text(
                    'Back to Home',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _detailRow(String label, String value, {bool highlight = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 82,
              child: Text(label,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 13)),
            ),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: highlight ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
}
