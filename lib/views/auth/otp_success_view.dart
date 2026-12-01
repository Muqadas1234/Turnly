import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../widgets/custom_button.dart';

class OtpSuccessView extends StatefulWidget {
  const OtpSuccessView({super.key});

  @override
  State<OtpSuccessView> createState() => _OtpSuccessViewState();
}

class _OtpSuccessViewState extends State<OtpSuccessView>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;
  String _userName = '';

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scaleAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _controller.forward();
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final data = await ApiService.getUserData();
    if (data != null && mounted) {
      setState(() => _userName = data['name'] ?? '');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              ScaleTransition(
                scale: _scaleAnim,
                child: Container(
                  width: 124,
                  height: 124,
                  decoration: BoxDecoration(
                    gradient: AppColors.servingGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.success.withValues(alpha: 0.28),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 64,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Account verified!',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _userName.isNotEmpty
                    ? 'Welcome to Turnly, $_userName!\nYour digital queue assistant is ready.'
                    : 'Your account is verified!\nWelcome to Turnly.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14.5,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const Spacer(flex: 3),
              CustomButton(
                label: 'Get Started',
                icon: Icons.arrow_forward_rounded,
                onPressed: () => Get.offAllNamed(AppRoutes.home),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
