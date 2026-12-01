import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/doctor_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/mobile_ui.dart';

/// Step 6: Visual Doctor Schedule Screen.
/// Lets managers set working days (Mon–Sun), shifts, per-patient minutes, live token count,
/// reserved walk-in tokens, advance booking window, and "Copy to all days".
class DoctorScheduleView extends StatefulWidget {
  final DoctorModel? initialDoctor;

  const DoctorScheduleView({super.key, this.initialDoctor});

  @override
  State<DoctorScheduleView> createState() => _DoctorScheduleViewState();
}

class _DoctorScheduleViewState extends State<DoctorScheduleView> {
  static const List<String> _weekDays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  final ManagerViewModel _vm = Get.find<ManagerViewModel>();
  final _tokensOverrideC = TextEditingController();

  DoctorModel? _selectedDoctor;
  String _activeDay = 'Mon';
  int _slotMinutes = 10;
  int _walkinReserve = 2;
  int _advanceDays = 3;
  bool _loadingSchedules = false;
  final Map<String, List<_ShiftSlot>> _dayShifts = {};

  @override
  void initState() {
    super.initState();
    final arg = Get.arguments;
    _selectedDoctor = widget.initialDoctor ?? (arg is DoctorModel ? arg : null);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initData());
  }

  Future<void> _initData() async {
    if (_vm.doctors.isEmpty) {
      await _vm.loadDoctors();
    }
    if (!mounted) return;
    _selectedDoctor ??= _vm.doctors.isNotEmpty ? _vm.doctors.first : null;
    if (_selectedDoctor != null) {
      await _loadSchedulesFor(_selectedDoctor!);
    }
  }

  Future<void> _loadSchedulesFor(DoctorModel doc) async {
    setState(() => _loadingSchedules = true);
    final saved = await _vm.loadDoctorSchedules(doc.id);
    if (!mounted) return;

    _dayShifts.clear();
    if (saved.isNotEmpty) {
      _slotMinutes = saved.first.slotMinutes;
      _walkinReserve = saved.first.walkinReserve;
      _advanceDays = saved.first.advanceBookingDays;
      for (final s in saved) {
        if (!s.isActive) continue;
        final day = _normalizeDay(s.dayOfWeek);
        _dayShifts.putIfAbsent(day, () => []).add(
              _ShiftSlot(
                start: _parseTime(s.startTime, const TimeOfDay(hour: 9, minute: 0)),
                end: _parseTime(s.endTime, const TimeOfDay(hour: 13, minute: 0)),
                customTokens: s.totalTokens,
              ),
            );
      }
      if (_dayShifts.isNotEmpty) {
        _activeDay = _weekDays.firstWhere(
          (d) => _dayShifts.containsKey(d),
          orElse: () => 'Mon',
        );
      }
    } else {
      // Sensible default starter template (Mon–Fri 9 AM – 1 PM) when no schedule exists yet
      for (final d in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri']) {
        _dayShifts[d] = [
          _ShiftSlot(
            start: const TimeOfDay(hour: 9, minute: 0),
            end: const TimeOfDay(hour: 13, minute: 0),
          ),
        ];
      }
      _activeDay = 'Mon';
      _slotMinutes = doc.avgConsultMinutes > 0 ? doc.avgConsultMinutes : 10;
      _walkinReserve = 2;
      _advanceDays = 3;
    }

    setState(() => _loadingSchedules = false);
    _syncTokenCountInput();
  }

  String _normalizeDay(String raw) {
    final trimmed = raw.trim();
    for (final d in _weekDays) {
      if (trimmed.toLowerCase().startsWith(d.toLowerCase())) return d;
    }
    return 'Mon';
  }

  TimeOfDay _parseTime(String raw, TimeOfDay fallback) {
    final parts = raw.trim().split(':');
    if (parts.length < 2) return fallback;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1].replaceAll(RegExp(r'[^0-9]'), ''));
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return fallback;
    }
    return TimeOfDay(hour: h, minute: m);
  }

  @override
  void dispose() {
    _tokensOverrideC.dispose();
    super.dispose();
  }

  String _format12h(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final min = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$min $period';
  }

  String _format24h(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  int _computedTokensForDay(String day) {
    final shifts = _dayShifts[day] ?? const [];
    var total = 0;
    for (final s in shifts) {
      final startM = s.start.hour * 60 + s.start.minute;
      final endM = s.end.hour * 60 + s.end.minute;
      if (endM > startM && _slotMinutes > 0) {
        total += (endM - startM) ~/ _slotMinutes;
      }
    }
    return total;
  }

  void _syncTokenCountInput() {
    final shifts = _dayShifts[_activeDay] ?? const [];
    if (shifts.length == 1 && shifts.first.customTokens != null) {
      _tokensOverrideC.text = shifts.first.customTokens.toString();
    } else {
      _tokensOverrideC.text = _computedTokensForDay(_activeDay).toString();
    }
  }

  void _toggleDayWorking(String day, bool enabled) {
    setState(() {
      if (enabled) {
        _dayShifts[day] = [
          _ShiftSlot(
            start: const TimeOfDay(hour: 9, minute: 0),
            end: const TimeOfDay(hour: 13, minute: 0),
          ),
        ];
      } else {
        _dayShifts.remove(day);
      }
      _activeDay = day;
      _syncTokenCountInput();
    });
  }

  void _copyActiveDayToAll() {
    final source = _dayShifts[_activeDay];
    if (source == null || source.isEmpty) {
      Get.snackbar(
        'Day is off',
        'Enable $_activeDay and add a shift first before copying.',
      );
      return;
    }
    setState(() {
      for (final d in _weekDays) {
        _dayShifts[d] = source
            .map((s) => _ShiftSlot(start: s.start, end: s.end))
            .toList();
      }
    });
    Get.snackbar(
      'Copied',
      '$_activeDay schedule copied to all 7 days.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.shade50,
      colorText: Colors.green.shade900,
    );
  }

  Future<void> _saveSchedule() async {
    final doc = _selectedDoctor;
    if (doc == null) return;

    final shiftsPayload = <Map<String, dynamic>>[];
    for (final day in _weekDays) {
      final list = _dayShifts[day];
      if (list == null || list.isEmpty) continue;
      for (var i = 0; i < list.length; i++) {
        final s = list[i];
        final startM = s.start.hour * 60 + s.start.minute;
        final endM = s.end.hour * 60 + s.end.minute;
        if (endM <= startM) {
          Get.snackbar(
            'Check $day timing',
            'End time must be after start time for shift ${i + 1}.',
            backgroundColor: Colors.red.shade50,
            colorText: Colors.red.shade900,
          );
          return;
        }
        final autoCount = (endM - startM) ~/ _slotMinutes;
        var tokenCount = s.customTokens ?? (autoCount > 0 ? autoCount : 1);
        if (day == _activeDay && list.length == 1) {
          final typed = int.tryParse(_tokensOverrideC.text.trim());
          if (typed != null && typed > 0) tokenCount = typed;
        }
        if (tokenCount < _walkinReserve) {
          Get.snackbar(
            'Walk-in reserve too high',
            'Reserved walk-in tokens ($_walkinReserve) cannot exceed total tokens ($tokenCount) on $day.',
            backgroundColor: Colors.orange.shade50,
            colorText: Colors.orange.shade900,
          );
          return;
        }

        shiftsPayload.add({
          'day_of_week': day,
          'shift_index': i + 1,
          'start_time': _format24h(s.start),
          'end_time': _format24h(s.end),
          'slot_minutes': _slotMinutes,
          'total_tokens': tokenCount,
          'walkin_reserve': _walkinReserve,
          'advance_booking_days': _advanceDays,
        });
      }
    }

    if (shiftsPayload.isEmpty) {
      Get.snackbar(
        'Select at least 1 day',
        'Turn on at least one working day before saving.',
        backgroundColor: Colors.orange.shade50,
        colorText: Colors.orange.shade900,
      );
      return;
    }

    final ok = await _vm.saveDoctorSchedules(doc.id, shiftsPayload);
    if (ok && mounted) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context, true);
      } else {
        Get.offAllNamed(AppRoutes.managerDashboard);
      }
    }
  }

  void _goBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Get.offAllNamed(AppRoutes.managerDashboard);
    }
  }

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
                TurnlyBackButton(dark: true, onTap: _goBack),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Doctor Schedule',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        _selectedDoctor != null
                            ? 'Dr. ${_selectedDoctor!.name}'
                            : 'Select working days & timings',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Colors.white70,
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
              if (_vm.doctors.isEmpty && !_vm.isPortalLoading.value) {
                return _buildNoDoctorState();
              }
              if (_loadingSchedules) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: TurnlyShimmerList(itemCount: 3),
                );
              }
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDoctorSelectorCard(),
                    const SizedBox(height: 14),
                    _buildDaysAndShiftsCard(),
                    const SizedBox(height: 14),
                    _buildSlotAndTokensCard(),
                    const SizedBox(height: 14),
                    _buildBookingRulesCard(),
                    const SizedBox(height: 22),
                    CustomButton(
                      label: 'Save Schedule',
                      isLoading: _vm.isPortalLoading.value,
                      onPressed: _selectedDoctor == null ? null : _saveSchedule,
                      icon: Icons.check_circle_outline_rounded,
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorSelectorCard() {
    return TurnlyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Doctor',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            initialValue: _selectedDoctor?.id,
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFF3F6F9),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            items: _vm.doctors.map((d) {
              return DropdownMenuItem<int>(
                value: d.id,
                child: Text(
                  d.departmentName.isNotEmpty
                      ? 'Dr. ${d.name} (${d.departmentName})'
                      : 'Dr. ${d.name}',
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: (id) {
              if (id == null) return;
              final doc = _vm.doctors.firstWhereOrNull((d) => d.id == id);
              if (doc != null) {
                setState(() => _selectedDoctor = doc);
                _loadSchedulesFor(doc);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDaysAndShiftsCard() {
    final activeShifts = _dayShifts[_activeDay] ?? const [];
    final isDayOn = activeShifts.isNotEmpty;

    return TurnlyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '1. Working Days (Mon – Sun)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tap a day to view or edit its timings.',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 8,
            children: _weekDays.map((day) {
              final hasShifts = (_dayShifts[day] ?? const []).isNotEmpty;
              final selected = _activeDay == day;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _activeDay = day;
                    _syncTokenCountInput();
                  });
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary
                        : (hasShifts
                            ? AppColors.primaryExtraLight
                            : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : (hasShifts
                              ? AppColors.primary.withValues(alpha: 0.4)
                              : Colors.transparent),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        day,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? Colors.white
                              : (hasShifts
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary),
                        ),
                      ),
                      if (hasShifts && !selected) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.check_circle,
                          size: 13,
                          color: AppColors.primary,
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const Divider(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Available on $_activeDay',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Switch(
                value: isDayOn,
                activeThumbColor: AppColors.primary,
                onChanged: (v) => _toggleDayWorking(_activeDay, v),
              ),
            ],
          ),
          if (!isDayOn)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Doctor is OFF on $_activeDay. Turn the switch ON to add shifts.',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else ...[
            const SizedBox(height: 8),
            ...List.generate(activeShifts.length, (idx) {
              final shift = activeShifts[idx];
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Shift ${idx + 1}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const Spacer(),
                        if (activeShifts.length > 1)
                          InkWell(
                            onTap: () {
                              setState(() {
                                activeShifts.removeAt(idx);
                                _syncTokenCountInput();
                              });
                            },
                            child: const Text(
                              'Remove',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _TimePickerBox(
                            label: 'Start Time',
                            value: _format12h(shift.start),
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: shift.start,
                              );
                              if (picked != null) {
                                setState(() {
                                  shift.start = picked;
                                  shift.customTokens = null;
                                  _syncTokenCountInput();
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _TimePickerBox(
                            label: 'End Time',
                            value: _format12h(shift.end),
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: shift.end,
                              );
                              if (picked != null) {
                                setState(() {
                                  shift.end = picked;
                                  shift.customTokens = null;
                                  _syncTokenCountInput();
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _dayShifts[_activeDay]!.add(
                        _ShiftSlot(
                          start: const TimeOfDay(hour: 17, minute: 0),
                          end: const TimeOfDay(hour: 21, minute: 0),
                        ),
                      );
                      _syncTokenCountInput();
                    });
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('+ Add Shift'),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _copyActiveDayToAll,
                  icon: const Icon(Icons.copy_all_rounded, size: 18),
                  label: const Text('Copy to all days'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSlotAndTokensCard() {
    final autoTokens = _computedTokensForDay(_activeDay);
    return TurnlyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '2. Per Patient Time & Tokens',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Choose average time per patient checkup.',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Row(
            children: [5, 10, 15, 20].map((mins) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Center(child: Text('$mins min')),
                    selected: _slotMinutes == mins,
                    selectedColor: AppColors.primaryExtraLight,
                    onSelected: (_) {
                      setState(() {
                        _slotMinutes = mins;
                        for (final list in _dayShifts.values) {
                          for (final s in list) {
                            s.customTokens = null;
                          }
                        }
                        _syncTokenCountInput();
                      });
                    },
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primaryExtraLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.confirmation_number_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$autoTokens tokens will be created',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      Text(
                        'For $_activeDay (editable on right)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 72,
                  child: TextField(
                    controller: _tokensOverrideC,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingRulesCard() {
    return TurnlyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '3. Walk-in & Advance Booking',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reserved Walk-in Tokens',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Kept aside for walk-in patients',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _walkinReserve > 0
                    ? () => setState(() => _walkinReserve -= 1)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$_walkinReserve',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _walkinReserve += 1),
                icon: const Icon(
                  Icons.add_circle_outline,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Advance Booking Days',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'How many days in advance patients can book tokens.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Row(
            children: [1, 2, 3, 7].map((days) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Center(
                      child: Text(days == 1 ? '1 day' : '$days days'),
                    ),
                    selected: _advanceDays == days,
                    selectedColor: AppColors.primaryExtraLight,
                    onSelected: (_) => setState(() => _advanceDays = days),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildNoDoctorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: TurnlyCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.primaryExtraLight,
                child: Icon(
                  Icons.medical_services_rounded,
                  size: 30,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Add a Doctor First',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Add at least one doctor before setting up their schedule.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              CustomButton(
                label: 'Go to Doctors',
                onPressed: () => Get.toNamed(AppRoutes.doctorManagement),
                icon: Icons.person_add_alt_1_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShiftSlot {
  TimeOfDay start;
  TimeOfDay end;
  int? customTokens;

  _ShiftSlot({required this.start, required this.end, this.customTokens});
}

class _TimePickerBox extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _TimePickerBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.access_time_rounded,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
