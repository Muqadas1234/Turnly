import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/doctor_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/routes.dart';
import '../../viewmodels/manager_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/mobile_ui.dart';

/// Step 7 (Screen 5 from UI): Leave and Holidays — Mark Leave Calendar.
/// Manager picks a doctor (or toggles Hospital Holiday for all doctors), taps dates
/// directly on the inline monthly calendar, and saves.
class LeaveHolidaysView extends StatefulWidget {
  final bool embedded;
  final DoctorModel? initialDoctor;

  const LeaveHolidaysView({
    super.key,
    this.embedded = false,
    this.initialDoctor,
  });

  @override
  State<LeaveHolidaysView> createState() => _LeaveHolidaysViewState();
}

class _LeaveHolidaysViewState extends State<LeaveHolidaysView> {
  ManagerViewModel get _vm => Get.isRegistered<ManagerViewModel>()
      ? Get.find<ManagerViewModel>()
      : Get.put(ManagerViewModel(), permanent: true);
  final _reasonC = TextEditingController();

  DoctorModel? _selectedDoctor;
  bool _hospitalHolidayMode = false;
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  final Set<String> _selectedDates = <String>{};

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  void initState() {
    super.initState();
    final arg = Get.arguments;
    _selectedDoctor = widget.initialDoctor ?? (arg is DoctorModel ? arg : null);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    await Future.wait([
      _vm.loadDoctors(),
      _vm.loadLeavesAndHolidays(),
    ]);
    if (!mounted) return;
    setState(() {
      _selectedDoctor ??= _vm.doctors.isNotEmpty ? _vm.doctors.first : null;
      _syncSelectedFromSaved();
    });
  }

  void _syncSelectedFromSaved() {
    _selectedDates.clear();
    if (_hospitalHolidayMode) {
      for (final h in _vm.hospitalHolidays) {
        _selectedDates.add(h.holidayDate);
      }
    } else if (_selectedDoctor != null) {
      for (final l in _vm.doctorLeaves) {
        if (l.doctorId == _selectedDoctor!.id) {
          _selectedDates.add(l.leaveDate);
        }
      }
    }
  }

  @override
  void dispose() {
    _reasonC.dispose();
    super.dispose();
  }

  String _isoDate(DateTime d) {
    final y = d.year.toString();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Future<void> _saveDates() async {
    if (_selectedDates.isEmpty && !_hospitalHolidayMode && _selectedDoctor != null) {
      final ok = await _vm.saveDoctorLeaves(
        doctorId: _selectedDoctor!.id,
        dates: const [],
        reason: _reasonC.text.trim(),
      );
      if (ok) _reasonC.clear();
      return;
    }

    if (_hospitalHolidayMode) {
      if (_selectedDates.isEmpty) {
        Get.snackbar('Select dates', 'Tap calendar dates for the holiday.');
        return;
      }
      final ok = await _vm.addHospitalHolidays(
        dates: _selectedDates.toList()..sort(),
        title: _reasonC.text.trim().isNotEmpty
            ? _reasonC.text.trim()
            : 'Hospital Holiday',
      );
      if (ok) {
        _reasonC.clear();
        setState(() {
          _hospitalHolidayMode = false;
          _syncSelectedFromSaved();
        });
      }
      return;
    }

    if (_selectedDoctor == null) {
      Get.snackbar('Select doctor', 'Please add a doctor first.');
      return;
    }
    final ok = await _vm.saveDoctorLeaves(
      doctorId: _selectedDoctor!.id,
      dates: _selectedDates.toList()..sort(),
      reason: _reasonC.text.trim(),
    );
    if (ok) _reasonC.clear();
  }

  void _goBack() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Get.offAllNamed(AppRoutes.managerDashboard);
    }
  }

  Future<void> _openSavedLeavesSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.72,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD5DCE3),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Saved Leaves & Holidays',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Obx(() {
                final holidays = _vm.hospitalHolidays;
                final leaves = _vm.doctorLeaves;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  children: [
                    ...holidays.map(
                      (h) => ListTile(
                        leading: const Icon(
                          Icons.domain_disabled_rounded,
                          color: AppColors.error,
                        ),
                        title: Text(
                          h.holidayDate,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          h.title.isNotEmpty ? h.title : 'Hospital Holiday',
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.error,
                          ),
                          onPressed: () => _vm.deleteHospitalHoliday(h.id),
                        ),
                      ),
                    ),
                    ...leaves.map(
                      (l) => ListTile(
                        leading: const Icon(
                          Icons.person_off_outlined,
                          color: AppColors.primary,
                        ),
                        title: Text(
                          l.leaveDate,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text('Dr. ${l.doctorName}'),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.error,
                          ),
                          onPressed: () => _vm.deleteDoctorLeave(l.id),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        TurnlyHeroHeader(
          bottomRadius: 24,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Row(
            children: [
              if (!widget.embedded) ...[
                TurnlyBackButton(dark: true, onTap: _goBack),
                const SizedBox(width: 12),
              ],
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Leave and holidays',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Mark Leave',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Obx(() {
              final docsCount = _vm.doctors.length;
              final holidaysCount = _vm.hospitalHolidays.length;
              final leavesCount = _vm.doctorLeaves.length;
              final busy = _vm.isPortalLoading.value;
              assert(docsCount >= 0 && holidaysCount >= 0 && leavesCount >= 0);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!_hospitalHolidayMode) ...[
                    const Text(
                      'Doctor',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          isExpanded: true,
                          value: _selectedDoctor?.id,
                          hint: const Text('Select doctor'),
                          items: _vm.doctors.map((d) {
                            return DropdownMenuItem<int>(
                              value: d.id,
                              child: Text('Dr. ${d.name}'),
                            );
                          }).toList(),
                          onChanged: (id) {
                            if (id == null) return;
                            final doc = _vm.doctors.firstWhereOrNull(
                              (d) => d.id == id,
                            );
                            if (doc != null) {
                              setState(() {
                                _selectedDoctor = doc;
                                _syncSelectedFromSaved();
                              });
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ] else ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.amber.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.event_busy_rounded,
                            color: Colors.amber.shade900,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Hospital Holiday Mode — All doctors closed on selected dates.',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: Colors.amber.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  _buildCalendarCard(),
                  const SizedBox(height: 10),
                  Text(
                    '${_selectedDates.length} day${_selectedDates.length == 1 ? '' : 's'} selected. Patients cannot book these dates.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: _reasonC,
                    label: _hospitalHolidayMode
                        ? 'Holiday Name (Optional)'
                        : 'Reason (Optional)',
                    hint: _hospitalHolidayMode
                        ? 'e.g., Eid Holiday'
                        : 'e.g., Conference / Personal Leave',
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _hospitalHolidayMode = !_hospitalHolidayMode;
                          _syncSelectedFromSaved();
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryDark,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        _hospitalHolidayMode
                            ? '← Back to Single Doctor Leave'
                            : '+ Hospital holiday for all doctors',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    label: _hospitalHolidayMode
                        ? 'Save Hospital Holiday'
                        : 'Save Leave',
                    isLoading: busy,
                    onPressed: _saveDates,
                  ),

                  if (_vm.hospitalHolidays.isNotEmpty ||
                      _vm.doctorLeaves.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton.icon(
                        onPressed: _openSavedLeavesSheet,
                        icon: const Icon(Icons.event_note_rounded, size: 18),
                        label: Text(
                          'View Saved Leaves & Holidays (${_vm.doctorLeaves.length + _vm.hospitalHolidays.length})',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            }),
          ),
        ),
      ],
    );

    if (widget.embedded) return content;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: content,
    );
  }

  Widget _buildCalendarCard() {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final leadingEmpty = firstDay.weekday - 1; // Mon = 1 -> 0 leading
    final todayIso = _isoDate(DateTime.now());
    final holidaySet = _vm.hospitalHolidays.map((h) => h.holidayDate).toSet();

    return TurnlyCard(
      child: Column(
        children: [
          Row(
            children: [
              Text(
                '${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () {
                  setState(() {
                    _visibleMonth = DateTime(
                      _visibleMonth.year,
                      _visibleMonth.month - 1,
                    );
                  });
                },
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    _visibleMonth = DateTime(
                      _visibleMonth.year,
                      _visibleMonth.month + 1,
                    );
                  });
                },
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                .map(
                  (d) => SizedBox(
                    width: 36,
                    child: Center(
                      child: Text(
                        d,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemCount: leadingEmpty + daysInMonth,
            itemBuilder: (_, idx) {
              if (idx < leadingEmpty) return const SizedBox.shrink();
              final dayNum = idx - leadingEmpty + 1;
              final date = DateTime(_visibleMonth.year, _visibleMonth.month, dayNum);
              final iso = _isoDate(date);
              final isSelected = _selectedDates.contains(iso);
              final isHoliday = holidaySet.contains(iso);
              final isToday = iso == todayIso;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedDates.remove(iso);
                    } else {
                      _selectedDates.add(iso);
                    }
                  });
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : (isHoliday
                            ? Colors.red.shade50
                            : Colors.transparent),
                    borderRadius: BorderRadius.circular(10),
                    border: isToday && !isSelected
                        ? Border.all(color: AppColors.primary, width: 1.5)
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      '$dayNum',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? Colors.white
                            : (isHoliday
                                ? AppColors.error
                                : AppColors.textPrimary),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
