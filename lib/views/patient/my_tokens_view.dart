import 'dart:async';
import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../utils/token_display.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';
import 'my_token_view.dart';

class MyTokensView extends StatefulWidget {
  final VoidCallback? onBack;

  const MyTokensView({super.key, this.onBack});

  @override
  State<MyTokensView> createState() => _MyTokensViewState();
}

class _MyTokensViewState extends State<MyTokensView> {
  late final PatientViewModel _vm;
  Timer? _poll;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _vm = Get.find<PatientViewModel>();
    _refresh();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait([
      _vm.fetchTokens(scope: 'active'),
      _vm.fetchTokens(scope: 'history'),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final showBack = widget.onBack != null || Navigator.canPop(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 26,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (showBack) ...[
                      TurnlyBackButton(
                        dark: true,
                        onTap: () {
                          if (Navigator.canPop(context)) {
                            Navigator.of(context).pop();
                          } else if (widget.onBack != null) {
                            widget.onBack!();
                          } else {
                            Get.offAllNamed(AppRoutes.home);
                          }
                        },
                      ),
                      const SizedBox(width: 12),
                    ],
                    const Expanded(
                      child: Text(
                        'My Tokens',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Track active queue positions & past appointments',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 16),
                _buildSegmented(),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              color: AppColors.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                child: Obx(() {
                  final loading = _vm.isLoadingTokens.value;
                  final active =
                      _vm.activeTokens.map((m) => TokenInfo(m)).toList();
                  final history =
                      _vm.historyTokens.map((m) => TokenInfo(m)).toList();

                  if (_selectedTab == 0) {
                    if (active.isEmpty) {
                      return loading
                          ? const TurnlyShimmerList(
                              itemCount: 3, itemHeight: 140)
                          : _buildEmptyState();
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final t in active) ...[
                          _buildActiveTokenCard(t),
                          const SizedBox(height: 16),
                        ],
                        if (history.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Recent History',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          for (final t in history.take(3)) ...[
                            _buildHistoryItem(t),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ],
                    );
                  }

                  if (history.isEmpty) {
                    return loading
                        ? const TurnlyShimmerList(itemCount: 4, itemHeight: 82)
                        : const Padding(
                            padding: EdgeInsets.only(top: 60),
                            child: Center(
                              child: TurnlyCard(
                                padding: EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.history_rounded,
                                        size: 38, color: AppColors.textHint),
                                    SizedBox(height: 10),
                                    Text(
                                      'No past tokens yet',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                  }
                  return Column(
                    children: [
                      for (final t in history) ...[
                        _buildHistoryItem(t),
                        const SizedBox(height: 12),
                      ],
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmented() {
    Widget label(int i, String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: _selectedTab == i ? FontWeight.w800 : FontWeight.w600,
              color: _selectedTab == i ? AppColors.primaryDark : Colors.white,
            ),
          ),
        );
    return CustomSlidingSegmentedControl<int>(
      initialValue: _selectedTab,
      isStretch: true,
      children: {0: label(0, 'Active'), 1: label(1, 'History')},
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
      ),
      thumbDecoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(11),
        boxShadow: AppColors.softShadow,
      ),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeInOut,
      onValueChanged: (v) => setState(() => _selectedTab = v),
    );
  }

  Widget _buildActiveTokenCard(TokenInfo t) {
    final isServing = t.phase == TokenPhase.serving;

    return TurnlyCard(
      onTap: () => Get.to(() => MyTokenView(token: t.raw)),
      padding: EdgeInsets.zero,
      radius: 22,
      borderColor:
          isServing ? AppColors.success.withValues(alpha: 0.5) : null,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            decoration: BoxDecoration(
              gradient: isServing
                  ? AppColors.servingGradient
                  : AppColors.heroGradient,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(21)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOKEN NUMBER',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.numberLabel,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isServing) ...[
                        const Icon(Icons.record_voice_over_rounded,
                            size: 13, color: Colors.white),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        t.statusLabel.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.doctorLine,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  t.patientLine,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                _iconLine(Icons.location_on_outlined, t.hospital),
                const SizedBox(height: 6),
                _iconLine(Icons.access_time_rounded, t.queueInfo),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: CustomButton(
                        label: 'Track Live',
                        height: 44,
                        icon: Icons.radar_rounded,
                        backgroundColor: AppColors.primaryExtraLight,
                        textColor: AppColors.primaryDark,
                        onPressed: () =>
                            Get.to(() => MyTokenView(token: t.raw)),
                      ),
                    ),
                    if (t.canCancel) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: CustomButton(
                          label: 'Cancel',
                          height: 44,
                          backgroundColor: AppColors.errorBg,
                          textColor: AppColors.error,
                          onPressed: () => _confirmCancel(t),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconLine(IconData icon, String text) => Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      );

  Widget _buildHistoryItem(TokenInfo t) {
    final isDone = t.phase == TokenPhase.done;
    final date = t.dateLabel.isEmpty ? '' : '${t.dateLabel} · ';
    return TurnlyCard(
      padding: const EdgeInsets.all(14),
      radius: 18,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration:
                BoxDecoration(color: t.statusBg, shape: BoxShape.circle),
            child: Icon(
              isDone ? Icons.check_rounded : Icons.close_rounded,
              color: t.statusColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.doctorLine,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$date${t.hospital} · Token ${t.numberLabel}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          TurnlyStatusPill(
            label: t.statusLabel,
            bg: t.statusBg,
            textColor: t.statusColor,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return TurnlyCard(
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 28),
      radius: 24,
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: AppColors.primaryExtraLight,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.confirmation_number_outlined,
              size: 42,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'No active tokens',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Book a token from home and skip the waiting room. Your live queue position will show up here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 28),
          CustomButton(
            label: 'Find a Hospital',
            icon: Icons.search_rounded,
            onPressed: () => Get.offAllNamed(AppRoutes.home),
          ),
        ],
      ),
    );
  }

  void _confirmCancel(TokenInfo t) {
    final id = t.id;
    if (id == null) return;
    Get.defaultDialog(
      title: 'Cancel Token',
      titleStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      middleText: 'Are you sure you want to cancel token ${t.numberLabel}?',
      textConfirm: 'Yes, Cancel',
      textCancel: 'Keep Token',
      confirmTextColor: AppColors.surface,
      buttonColor: AppColors.error,
      cancelTextColor: AppColors.textSecondary,
      onConfirm: () async {
        Get.back();
        final res = await _vm.cancelToken(id);
        final ok = res['success'] == true;
        Get.snackbar(
          ok ? 'Token Cancelled' : 'Could not cancel',
          ok
              ? 'Token ${t.numberLabel} has been cancelled.'
              : (res['message']?.toString() ?? 'Please try again.'),
          backgroundColor: ok ? AppColors.success : AppColors.error,
          colorText: AppColors.surface,
        );
        if (ok) _vm.fetchTokens(scope: 'history');
      },
    );
  }
}
