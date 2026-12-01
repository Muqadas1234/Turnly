import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../../utils/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';

class OtpView extends StatefulWidget {
  const OtpView({super.key});

  @override
  State<OtpView> createState() => _OtpViewState();
}

class _OtpViewState extends State<OtpView> {
  final _otpController = TextEditingController();
  late String _email;
  int _secondsLeft = 60;
  Timer? _timer;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    _email = Get.arguments?['email'] ?? '';
    _startTimer();
  }

  void _startTimer() {
    _secondsLeft = 60;
    _canResend = false;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_secondsLeft > 0) {
          _secondsLeft--;
        } else {
          _canResend = true;
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _submit() {
    final code = _otpController.text.trim();
    if (code.length == 6) {
      Get.find<AuthViewModel>().verifyOtp(email: _email, otpCode: code);
    } else {
      Get.snackbar('Error', 'Please enter the 6-digit code',
          backgroundColor: AppColors.errorBg, colorText: AppColors.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authVm = Get.find<AuthViewModel>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 30,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TurnlyBackButton(dark: true, onTap: () => Get.back()),
                const SizedBox(height: 20),
                const Text(
                  'Verify email',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Colors.white.withValues(alpha: 0.88),
                      height: 1.45,
                    ),
                    children: [
                      const TextSpan(text: 'We sent a 6-digit code to '),
                      TextSpan(
                        text: _email,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              child: TurnlyCard(
                padding: const EdgeInsets.all(20),
                radius: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Enter verification code',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    PinCodeTextField(
                      appContext: context,
                      length: 6,
                      controller: _otpController,
                      animationType: AnimationType.fade,
                      keyboardType: TextInputType.number,
                      pinTheme: PinTheme(
                        shape: PinCodeFieldShape.box,
                        borderRadius: BorderRadius.circular(14),
                        fieldHeight: 54,
                        fieldWidth: 44,
                        activeFillColor: AppColors.primaryExtraLight,
                        inactiveFillColor: AppColors.background,
                        selectedFillColor: Colors.white,
                        activeColor: AppColors.primary,
                        inactiveColor: AppColors.border,
                        selectedColor: AppColors.primaryLight,
                      ),
                      enableActiveFill: true,
                      textStyle: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                      onCompleted: (code) {
                        authVm.verifyOtp(email: _email, otpCode: code);
                      },
                      onChanged: (_) {},
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (!_canResend) ...[
                          const Text(
                            'Resend code in ',
                            style: TextStyle(
                                fontSize: 13.5, color: AppColors.textSecondary),
                          ),
                          Text(
                            '0:${_secondsLeft.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ] else
                          GestureDetector(
                            onTap: () {
                              authVm.resendOtp(email: _email);
                              _startTimer();
                            },
                            child: const Text(
                              'Resend code',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Center(
                      child: Text(
                        'OTP can take up to a minute to arrive.',
                        style: TextStyle(fontSize: 12, color: AppColors.textHint),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Obx(() => CustomButton(
                          label: 'Verify & Continue',
                          isLoading: authVm.isLoading.value,
                          onPressed: _submit,
                        )),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
