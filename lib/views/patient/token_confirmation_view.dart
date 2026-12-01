import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../utils/token_display.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';

/// Screen 6 (Redesigned Digital Token Pass):
/// Spacious, airy, executive layout showing Token #, Live Queue status & progress bar,
/// structured Patient / Doctor / Hospital / Fee details, and View My Tokens / Back / Cancel actions.
class TokenConfirmationView extends StatefulWidget {
  const TokenConfirmationView({super.key});

  @override
  State<TokenConfirmationView> createState() => _TokenConfirmationViewState();
}

class _TokenConfirmationViewState extends State<TokenConfirmationView> {
  late final PatientViewModel _vm;
  bool _cancelling = false;

  @override
  void initState() {
    super.initState();
    _vm = Get.find<PatientViewModel>();
    _vm.fetchActiveToken();
  }

  String _val(Map<String, dynamic> map, List<String> keys,
      {String fallback = '—'}) {
    for (final k in keys) {
      final v = map[k];
      if (v != null && v.toString().trim().isNotEmpty) return v.toString();
    }
    return fallback;
  }

  Future<void> _confirmCancel(Map<String, dynamic> token) async {
    final tokenId = int.tryParse((token['id'] ?? '').toString());
    if (tokenId == null) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Cancel Token?'),
        content: const Text(
          'Are you sure you want to cancel this booked token?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Token'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text(
              'Yes, Cancel',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    if (yes != true) return;
    setState(() => _cancelling = true);
    try {
      final res = await ApiService.cancelMyToken(tokenId);
      if (res['success'] == true) {
        await _vm.fetchActiveToken();
        Get.offAllNamed(AppRoutes.home);
        Get.snackbar(
          'Token Cancelled',
          'Your token has been cancelled.',
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        Get.snackbar(
          'Cannot Cancel',
          (res['message'] ?? 'Unable to cancel token.').toString(),
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade900,
        );
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Obx(() {
        final token = _vm.activeToken.value;
        if (_vm.isLoadingTokens.value && token == null) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }
        if (token == null) {
          return SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: TurnlyCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.confirmation_number_outlined,
                        size: 48,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Token Booked Successfully',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      CustomButton(
                        label: 'View My Tokens',
                        onPressed: () => Get.toNamed(AppRoutes.myTokens),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => Get.offAllNamed(AppRoutes.home),
                        child: const Text('Back to Home'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final info = TokenInfo(token);
        final tokenNumber = _val(token, ['token_number', 'number']);
        final doctor = _val(token, ['doctor_name'], fallback: 'Assigned doctor');
        final dept = _val(token, ['department_name'], fallback: '');
        final hospital = _val(token, ['hospital_name'], fallback: 'Hospital');
        final address = _val(token, ['hospital_address'], fallback: '');
        final date = _val(token, ['booking_date', 'date']);
        final patientName = _val(token, ['patient_name'], fallback: 'Patient');
        final age = token['patient_age'];
        final gender = (token['patient_gender'] ?? '').toString();
        final phone = (token['patient_phone'] ?? token['account_phone'] ?? '').toString();
        final notes = (token['notes'] ?? '').toString();
        final fee = int.tryParse((token['fee'] ?? 0).toString()) ?? 0;
        final paymentMode =
            (token['payment_mode'] ?? 'pay_at_hospital').toString();
        final nowServing = token['now_serving'];
        final ahead = info.ahead ?? 0;
        final tokenNumInt = int.tryParse(tokenNumber) ?? 1;
        final servingNumInt =
            nowServing != null ? int.tryParse(nowServing.toString()) ?? 0 : 0;
        final progress = tokenNumInt > 0
            ? (servingNumInt / tokenNumInt).clamp(0.08, 1.0)
            : 0.15;

        final patientMeta = [
          patientName,
          if (age != null) '$age yrs',
          if (gender.isNotEmpty) gender,
        ].join(' · ');

        return Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                  child: Column(
                    children: [
                      // Crisp Emerald Success Header
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          gradient: AppColors.servingGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.success.withValues(alpha: 0.25),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 38,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Token Booked!',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'We will notify you when your turn is near',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Executive Boarding-Pass Card
                      TurnlyCard(
                        padding: EdgeInsets.zero,
                        radius: 24,
                        child: Column(
                          children: [
                            // Top Gradient Ticket Banner
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 20,
                              ),
                              decoration: const BoxDecoration(
                                gradient: AppColors.heroGradient,
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(24),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    'YOUR TOKEN NUMBER',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.1,
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '#$tokenNumber',
                                    style: const TextStyle(
                                      fontSize: 48,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      height: 1.05,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      date,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Live Queue Tracker Section
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryExtraLight,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          nowServing != null
                                              ? 'Now serving: #$nowServing'
                                              : 'Queue ready',
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primaryDark,
                                          ),
                                        ),
                                        Text(
                                          ahead > 0
                                              ? '$ahead ahead of you'
                                              : 'Next in line',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 7,
                                        backgroundColor: Colors.white,
                                        valueColor:
                                            const AlwaysStoppedAnimation<Color>(
                                          AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Clean Spacious Visit Details
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                              child: Column(
                                children: [
                                  _infoRow(
                                    Icons.person_outline_rounded,
                                    'Patient',
                                    patientMeta,
                                  ),
                                  if (phone.isNotEmpty)
                                    _infoRow(
                                      Icons.phone_outlined,
                                      'Phone',
                                      phone,
                                    ),
                                  _infoRow(
                                    Icons.medical_services_outlined,
                                    'Doctor',
                                    dept.isNotEmpty
                                        ? '${doctor.startsWith('Dr.') ? doctor : 'Dr. $doctor'} · $dept'
                                        : (doctor.startsWith('Dr.')
                                            ? doctor
                                            : 'Dr. $doctor'),
                                  ),
                                  _infoRow(
                                    Icons.local_hospital_outlined,
                                    'Hospital',
                                    address.isNotEmpty
                                        ? '$hospital, $address'
                                        : hospital,
                                  ),
                                  if (fee > 0)
                                    _infoRow(
                                      Icons.payments_outlined,
                                      'Fee',
                                      'Rs. $fee · ${paymentMode == 'online' ? 'Online' : 'Pay at Hospital'}',
                                      highlight: true,
                                    ),
                                  if (notes.isNotEmpty)
                                    _infoRow(
                                      Icons.notes_rounded,
                                      'Problem',
                                      notes,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Docked Clean Bottom Bar
            Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: AppColors.navShadow,
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomButton(
                      label: 'View My Tokens',
                      icon: Icons.confirmation_number_outlined,
                      onPressed: () => Get.toNamed(AppRoutes.myTokens),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton(
                              onPressed: () => Get.offAllNamed(AppRoutes.home),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                side: const BorderSide(color: AppColors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Back to Home',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton(
                              onPressed:
                                  _cancelling ? null : () => _confirmCancel(token),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: BorderSide(
                                  color: AppColors.error.withValues(alpha: 0.45),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                _cancelling ? 'Cancelling...' : 'Cancel Token',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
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
          ],
        );
      }),
    );
  }

  Widget _infoRow(
    IconData icon,
    String label,
    String value, {
    bool highlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: AppColors.primary),
          const SizedBox(width: 10),
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: highlight ? AppColors.primaryDark : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
