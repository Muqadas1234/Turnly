import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shimmer/shimmer.dart';

import '../utils/app_colors.dart';

/// Nav item specification for [TurnlyBottomNav].
class TurnlyNavItem {
  final String label;
  final String? svgAsset;
  final IconData? icon;
  final IconData? activeIcon;

  const TurnlyNavItem({
    required this.label,
    this.svgAsset,
    this.icon,
    this.activeIcon,
  });
}

/// Sleek mobile-native bottom navigation bar with soft top elevation and
/// active capsule pill indicator.
class TurnlyBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<TurnlyNavItem> items;

  const TurnlyBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: AppColors.navShadow,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final item = items[i];
              final selected = currentIndex == i;
              final color = selected ? AppColors.primaryDark : AppColors.textHint;

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: EdgeInsets.symmetric(
                          horizontal: selected ? 18 : 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primaryExtraLight
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: item.svgAsset != null
                            ? SvgPicture.asset(
                                item.svgAsset!,
                                width: 21,
                                height: 21,
                                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                              )
                            : Icon(
                                selected
                                    ? (item.activeIcon ?? item.icon)
                                    : item.icon,
                                size: 22,
                                color: color,
                              ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? AppColors.primaryDark : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Curved mobile hero header with subtle decorative spheres and gradient.
class TurnlyHeroHeader extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double bottomRadius;

  const TurnlyHeroHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24),
    this.bottomRadius = 28,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(bottomRadius)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22075E58),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -36,
            right: -24,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Positioned(
            bottom: -45,
            left: -30,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: padding,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tactile circular back button for mobile app bars.
class TurnlyBackButton extends StatelessWidget {
  final VoidCallback? onTap;
  final bool dark;

  const TurnlyBackButton({super.key, this.onTap, this.dark = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: dark
          ? Colors.white.withValues(alpha: 0.16)
          : AppColors.surface,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap ?? () => Navigator.of(context).maybePop(),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: dark ? null : Border.all(color: AppColors.subtleBorder),
            boxShadow: dark ? null : AppColors.softShadow,
          ),
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 16,
            color: dark ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// Elevated mobile card container (replaces flat 1px grey bordered boxes).
class TurnlyCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final Color color;
  final Color? borderColor;
  final VoidCallback? onTap;

  const TurnlyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.radius = 20,
    this.color = AppColors.surface,
    this.borderColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final container = Container(
      width: double.infinity,
      margin: margin,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.4)
            : Border.all(color: Colors.white, width: 1),
        boxShadow: AppColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
    return container;
  }
}

/// Native mobile skeleton shimmer loader for card lists.
class TurnlyShimmerList extends StatelessWidget {
  final int itemCount;
  final double itemHeight;

  const TurnlyShimmerList({
    super.key,
    this.itemCount = 4,
    this.itemHeight = 96,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE6ECF2),
      highlightColor: const Color(0xFFF7FAFC),
      child: Column(
        children: List.generate(
          itemCount,
          (index) => Container(
            width: double.infinity,
            height: itemHeight,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
      ),
    );
  }
}

/// Status badge pill with optional leading dot or icon.
class TurnlyStatusPill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color textColor;
  final IconData? icon;
  final bool showDot;

  const TurnlyStatusPill({
    super.key,
    required this.label,
    required this.bg,
    required this.textColor,
    this.icon,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: textColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 12, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
