import 'package:easy_stepper/easy_stepper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/app_colors.dart';
import '../../utils/token_display.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';

/// Live queue tracking for one token.
class MyTokenView extends StatefulWidget {
  final Map<String, dynamic>? token;
  const MyTokenView({super.key, this.token});

  @override
  State<MyTokenView> createState() => _MyTokenViewState();
}

class _MyTokenViewState extends State<MyTokenView> {
  late final PatientViewModel _vm;
  Map<String, dynamic>? _snapshot;

  @override
  void initState() {
    super.initState();
    _vm = Get.find<PatientViewModel>();
    _snapshot = widget.token ?? _vm.activeToken.value;
    _vm.fetchActiveToken();
  }

  int? get _id => _snapshot == null ? null : TokenInfo(_snapshot!).id;

  Future<void> _reload() async {
    await _vm.fetchActiveToken();
    final id = _id;
    if (id == null) return;
    if (_vm.activeTokens.any((m) => TokenInfo(m).id == id)) return;
    if (_vm.historyTokens.any((m) => TokenInfo(m).id == id)) return;
    try {
      final res = await _vm.fetchTokenDetail(id);
      final data = res['token'] ?? res['data'];
      if (res['success'] == true && data is Map && mounted) {
        setState(() => _snapshot = Map<String, dynamic>.from(data));
      }
    } catch (_) {}
  }

  Map<String, dynamic>? _match(Iterable<Map<String, dynamic>> rows, int id) {
    for (final row in rows) {
      if (TokenInfo(row).id == id) return row;
    }
    return null;
  }

  TokenInfo? _current() {
    final base = _snapshot;
    final id = base == null ? null : TokenInfo(base).id;
    Map<String, dynamic>? live;
    if (id != null) {
      live = _match(_vm.activeTokens, id) ?? _match(_vm.historyTokens, id);
    } else if (_vm.activeTokens.isNotEmpty) {
      live = _vm.activeTokens.first;
    }
    if (live == null) return base == null ? null : TokenInfo(base);
    return TokenInfo({...base ?? {}, ...live});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 26,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Row(
              children: [
                TurnlyBackButton(dark: true, onTap: () => Get.back()),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live Queue Tracking',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Auto-syncing live queue position',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.sensors_rounded,
                          size: 13, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Obx(() {
              final tick = _vm.liveTick.value;
              if (tick < 0) return const SizedBox.shrink();
              final t = _current();
              if (t == null) {
                return _vm.isLoadingTokens.value
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: TurnlyShimmerList(itemCount: 3, itemHeight: 110),
                      )
                    : const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No token to track right now.',
                              style: TextStyle(color: AppColors.textSecondary)),
                        ),
                      );
              }
              return RefreshIndicator(
                onRefresh: _reload,
                color: AppColors.primary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      _mainCard(t),
                      const SizedBox(height: 16),
                      _metrics(t),
                      const SizedBox(height: 16),
                      _stepper(t),
                      if (t.phase == TokenPhase.serving) ...[
                        const SizedBox(height: 16),
                        TurnlyCard(
                          color: AppColors.successBg,
                          borderColor: AppColors.success.withValues(alpha: 0.4),
                          padding: const EdgeInsets.all(16),
                          radius: 18,
                          child: const Row(
                            children: [
                              Icon(Icons.record_voice_over_rounded,
                                  color: AppColors.successDark, size: 26),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'It’s Your Turn!',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: AppColors.successDark,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'You are currently being served. Please proceed to the doctor’s room.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (t.phase == TokenPhase.done) ...[
                        const SizedBox(height: 16),
                        TurnlyCard(
                          color: AppColors.successBg,
                          borderColor: AppColors.success.withValues(alpha: 0.4),
                          padding: const EdgeInsets.all(16),
                          radius: 18,
                          child: const Row(
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  color: AppColors.successDark, size: 26),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Consultation Completed',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: AppColors.successDark,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Your consultation has ended. Thank you for using Turnly!',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (t.canCancel) ...[
                        const SizedBox(height: 22),
                        CustomButton(
                          label: 'Cancel Token',
                          height: 48,
                          backgroundColor: AppColors.errorBg,
                          textColor: AppColors.error,
                          onPressed: () => _confirmCancel(t),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _mainCard(TokenInfo t) {
    final isServing = t.phase == TokenPhase.serving;
    return TurnlyCard(
      padding: EdgeInsets.zero,
      radius: 24,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
            decoration: BoxDecoration(
              gradient: isServing
                  ? AppColors.servingGradient
                  : AppColors.heroGradient,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    t.phase == TokenPhase.waiting
                        ? 'WAITING IN QUEUE'
                        : t.statusLabel.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'YOUR TOKEN NUMBER',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Colors.white.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  t.numberLabel,
                  style: const TextStyle(
                    fontSize: 54,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text(
                  t.doctor,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  t.department.isEmpty
                      ? t.hospital
                      : '${t.department} · ${t.hospital}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t.patientLine,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, IconData icon, Color color,
      Color bg) {
    return Expanded(
      child: TurnlyCard(
        padding: const EdgeInsets.all(14),
        radius: 18,
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 19, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metrics(TokenInfo t) {
    final serving = t.phase == TokenPhase.serving;
    final aheadText = serving ? '0' : (t.ahead?.toString() ?? '—');
    final waitText = serving
        ? 'Now'
        : (t.waitMinutes == null ? '—' : '~${t.waitMinutes}m');
    final nowServing = t.nowServing == null ? '—' : '#${t.nowServing}';
    return Column(
      children: [
        Row(children: [
          _metric(
            'Now Serving',
            serving ? t.numberLabel : nowServing,
            Icons.notifications_active_outlined,
            AppColors.successDark,
            AppColors.successBg,
          ),
          const SizedBox(width: 12),
          _metric(
            'Ahead of You',
            aheadText,
            Icons.groups_outlined,
            AppColors.primary,
            AppColors.primaryExtraLight,
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _metric(
            'Approx Wait',
            waitText,
            Icons.timer_outlined,
            AppColors.warning,
            AppColors.warningBg,
          ),
          const SizedBox(width: 12),
          _metric(
            'Date',
            t.dateLabel.isEmpty ? '—' : t.dateLabel,
            Icons.calendar_today_outlined,
            AppColors.skyBlue,
            AppColors.skyBlueBg,
          ),
        ]),
      ],
    );
  }

  Widget _stepper(TokenInfo t) {
    final active = t.stepIndex;
    const titles = ['Booked', 'Waiting', 'Serving', 'Done'];

    Widget dot(int i) {
      if (i < active) {
        return const CircleAvatar(
          radius: 13,
          backgroundColor: AppColors.primary,
          child: Icon(Icons.check, size: 15, color: AppColors.surface),
        );
      }
      if (i == active) {
        return Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surface,
            border: Border.all(color: AppColors.primary, width: 2.5),
          ),
          child: const Center(
            child: CircleAvatar(radius: 4, backgroundColor: AppColors.primary),
          ),
        );
      }
      return const CircleAvatar(radius: 13, backgroundColor: AppColors.border);
    }

    return TurnlyCard(
      padding: const EdgeInsets.symmetric(vertical: 14),
      radius: 20,
      child: Column(
        children: [
          EasyStepper(
            activeStep: active,
            stepRadius: 13,
            showStepBorder: false,
            showLoadingAnimation: false,
            titlesAreLargerThanSteps: true,
            lineStyle: const LineStyle(
              lineLength: 48,
              lineThickness: 2.5,
              lineType: LineType.normal,
              defaultLineColor: AppColors.border,
              finishedLineColor: AppColors.primary,
            ),
            steps: [
              for (var i = 0; i < titles.length; i++)
                EasyStep(customStep: dot(i), title: titles[i]),
            ],
          ),
          if (t.phase == TokenPhase.cancelled || t.phase == TokenPhase.skipped)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'This token was ${t.statusLabel.toLowerCase()}.',
                style: TextStyle(fontSize: 12, color: t.statusColor),
              ),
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
        if (ok) Get.back();
      },
    );
  }
}
