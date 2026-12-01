import 'package:flutter/material.dart';

class AppColors {
  // Brand — Clinical Emerald Teal & Deep Ocean Navy
  static const Color primary = Color(0xFF0D8A82);
  static const Color primaryLight = Color(0xFF14B8A6);
  static const Color primaryDark = Color(0xFF075E58);
  static const Color primaryDeep = Color(0xFF063F3B);
  static const Color primaryExtraLight = Color(0xFFE6F7F5);

  // Module aliases (all resolve to the brand family)
  static const Color tealPrimary = primary;
  static const Color tealDark = primaryDark;
  static const Color tealLight = primaryExtraLight;
  static const Color tealBorder = primaryLight;

  static const Color adminPrimary = primary;
  static const Color adminPrimaryLight = primaryExtraLight;
  static const Color adminPrimaryDark = primaryDark;

  static const Color accent = primary;
  static const Color accentLight = primaryExtraLight;
  static const Color darkGreen = primary;
  static const Color lightGreenWhistish = primaryExtraLight;

  // Healthcare Accents (for cards, pills, metrics)
  static const Color skyBlue = Color(0xFF0284C7);
  static const Color skyBlueBg = Color(0xFFE0F2FE);
  static const Color indigo = Color(0xFF6366F1);
  static const Color indigoBg = Color(0xFFEEF2FF);
  static const Color coral = Color(0xFFF43F5E);
  static const Color coralBg = Color(0xFFFFF1F2);

  // Status / feedback
  static const Color infoBg = Color(0xFFEFF6FF);
  static const Color infoBorder = Color(0xFFBFDBFE);
  static const Color infoText = Color(0xFF1E40AF);

  static const Color rejectedBg = Color(0xFFFEE2E2);
  static const Color rejectedText = Color(0xFFDC2626);

  static const Color suspendedBg = Color(0xFFFEF3C7);
  static const Color suspendedBorder = Color(0xFFFDE68A);
  static const Color suspendedText = Color(0xFFB45309);

  static const Color success = Color(0xFF10B981);
  static const Color successDark = Color(0xFF059669);
  static const Color successBg = Color(0xFFECFDF5);
  static const Color error = Color(0xFFEF4444);
  static const Color errorBg = Color(0xFFFEF2F2);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningBg = Color(0xFFFFFBEB);

  // Surfaces & text — Cool Clinical Mist Canvas + Midnight Navy Text
  static const Color background = Color(0xFFF3F7FA);
  static const Color surface = Colors.white;
  static const Color card = Colors.white;
  static const Color inputFill = Color(0xFFF8FAFC);

  static const Color border = Color(0xFFE2E8F0);
  static const Color subtleBorder = Color(0xFFF1F5F9);
  static const Color divider = Color(0xFFEEF2F6);

  static const Color textPrimary = Color(0xFF0F2942);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textHint = Color(0xFF94A3B8);

  // Admin status chips & chart colours
  static const Color adminPendingBg = Color(0xFFFEF3C7);
  static const Color adminPendingText = Color(0xFFD97706);

  static const Color adminApprovedBg = Color(0xFFD1FAE5);
  static const Color adminApprovedText = Color(0xFF059669);

  static const Color adminSuspendedBg = Color(0xFFFEE2E2);
  static const Color adminSuspendedText = Color(0xFFDC2626);
  static const Color adminSuspendedBorder = Color(0xFFFCA5A5);

  static const Color adminRejectBg = Color(0xFFFDE8E8);
  static const Color adminRejectText = Color(0xFFDC2626);

  static const Color adminBlue = Color(0xFF0284C7);
  static const Color adminBlueBg = Color(0xFFE0F2FE);
  static const Color adminPurple = Color(0xFF6366F1);
  static const Color adminPurpleBg = Color(0xFFEEF2FF);
  static const Color adminOrange = Color(0xFFEA580C);

  // Gradients for mobile hero headers, cards & CTAs
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryLight],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDeep, primaryDark, primary],
  );

  static const LinearGradient servingGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF047857), Color(0xFF10B981)],
  );

  // Mobile card & button elevation shadows (replaces boxy 1px borders)
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0D0F2942),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x050F2942),
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> softShadow = [
    BoxShadow(
      color: Color(0x0A0F2942),
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> primaryShadow = [
    BoxShadow(
      color: Color(0x380D8A82),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> navShadow = [
    BoxShadow(
      color: Color(0x160F2942),
      blurRadius: 24,
      offset: Offset(0, -4),
    ),
  ];
}
