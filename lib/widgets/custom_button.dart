import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

/// Mobile-native tactile primary button with soft shadow and optional gradient.
class CustomButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color backgroundColor;
  final Color textColor;
  final double height;
  final IconData? icon;
  final bool useGradient;

  const CustomButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.backgroundColor = AppColors.primary,
    this.textColor = Colors.white,
    this.height = 54,
    this.icon,
    this.useGradient = false,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = isLoading || onPressed == null;
    final showGradient =
        !disabled && (useGradient || backgroundColor == AppColors.primary);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: showGradient ? AppColors.primaryGradient : null,
        color: showGradient
            ? null
            : (disabled ? Colors.grey.shade300 : backgroundColor),
        boxShadow: (!disabled &&
                (backgroundColor == AppColors.primary || useGradient))
            ? AppColors.primaryShadow
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: disabled ? null : onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: isLoading
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: textColor,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 20, color: textColor),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: disabled ? Colors.grey.shade600 : textColor,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Custom reusable text action button (e.g., links, switch screens)
class CustomTextButton extends StatelessWidget {
  final String? leadText;
  final String actionText;
  final VoidCallback onTap;
  final Color actionColor;

  const CustomTextButton({
    super.key,
    this.leadText,
    required this.actionText,
    required this.onTap,
    this.actionColor = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leadText != null) ...[
          Text(
            leadText!,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
        ],
        GestureDetector(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Text(
              actionText,
              style: TextStyle(
                color: actionColor,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
