import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/mobile_ui.dart';
import 'token_confirmation_view.dart';

class BookingView extends StatefulWidget {
  const BookingView({super.key});

  @override
  State<BookingView> createState() => _BookingViewState();
}

class _BookingViewState extends State<BookingView> {
  final AuthViewModel _authVm = Get.find<AuthViewModel>();
  final PatientViewModel _patientVm = Get.find<PatientViewModel>();

  Map<String, dynamic> _doctor = {};
  Map<String, dynamic> _hospital = {};
  int _hospitalId = 0;

  DateTime _selectedDate = DateTime.now();

  bool _isForMyself = true;
  int? _selectedFamilyMemberId;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final args = (Get.arguments is Map) ? Get.arguments as Map : {};
    if (args['doctor'] is Map) {
      _doctor = Map<String, dynamic>.from(args['doctor'] as Map);
    }
    if (args['hospital'] is Map) {
      _hospital = Map<String, dynamic>.from(args['hospital'] as Map);
    }

    _hospitalId = int.tryParse(args['hospitalId']?.toString() ?? '') ??
        int.tryParse(_hospital['id']?.toString() ?? '') ??
        int.tryParse(_doctor['hospital_id']?.toString() ?? '') ??
        0;

    _selectedDate = DateTime.now();
    for (var i = 0; i <= _advanceDays; i++) {
      final candidate = DateTime.now().add(Duration(days: i));
      if (_isDateBookable(candidate)) {
        _selectedDate = candidate;
        break;
      }
    }
    _patientVm.fetchFamilyMembers();
  }

  int get _advanceDays {
    final v = int.tryParse((_doctor['advance_booking_days'] ?? 7).toString());
    return (v != null && v > 0) ? v : 7;
  }

  Set<String> get _blockedDates {
    final blocked = <String>{};
    final docLeaves = _doctor['leave_dates'];
    if (docLeaves is List) {
      for (final d in docLeaves) {
        final s = d.toString().trim();
        if (s.length >= 10) blocked.add(s.substring(0, 10));
      }
    }
    final hospHolidays = _hospital['holidays'] ?? _patientVm.hospitalHolidays;
    if (hospHolidays is List) {
      for (final d in hospHolidays) {
        final s = d.toString().trim();
        if (s.length >= 10) blocked.add(s.substring(0, 10));
      }
    }
    return blocked;
  }

  Set<String> get _workingWeekdays {
    const dayMap = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    final out = <String>{};
    final raw = _doctor['schedule_days'];
    if (raw is List) {
      for (final d in raw) {
        final low = d.toString().trim().toLowerCase();
        for (final key in dayMap) {
          if (low.startsWith(key)) out.add(key);
        }
      }
    }
    return out;
  }

  bool _isDateBookable(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    if (target.isBefore(today)) return false;
    if (target.isAfter(today.add(Duration(days: _advanceDays)))) return false;
    final iso = DateFormat('yyyy-MM-dd').format(target);
    if (_blockedDates.contains(iso)) return false;
    final workDays = _workingWeekdays;
    if (workDays.isNotEmpty) {
      const names = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
      if (!workDays.contains(names[target.weekday - 1])) return false;
    }
    return true;
  }

  Future<void> _confirmBooking() async {
    if (!_isForMyself && _selectedFamilyMemberId == null) {
      Get.snackbar(
        'Select family member',
        'Choose a saved family member or add one from the Family Members screen.',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        mainButton: TextButton(
          onPressed: () {
            Get.back();
            Get.toNamed('/family-members');
          },
          child: const Text('Add member', style: TextStyle(color: Colors.white)),
        ),
      );
      return;
    }

    final docId = int.tryParse(_doctor['id']?.toString() ?? '') ?? 0;
    final hospId = _hospitalId > 0
        ? _hospitalId
        : (int.tryParse(_doctor['hospital_id']?.toString() ?? '') ?? 0);

    if (docId == 0 || hospId == 0) {
      Get.snackbar(
        'Error',
        'Invalid doctor or hospital selection',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
      return;
    }

    final bookingDate = _selectedDate;

    setState(() => _isSubmitting = true);

    try {
      final response = await ApiService.bookToken(
        doctorId: docId,
        date: DateFormat('yyyy-MM-dd').format(bookingDate),
        familyMemberId: _isForMyself ? null : _selectedFamilyMemberId,
      );

      if (response['success'] == true) {
        await _patientVm.fetchActiveToken();
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        Get.to(() => const TokenConfirmationView());
        return;
      } else {
        if (!mounted) return;
        Get.snackbar(
          'Booking Failed',
          response['message'] ?? 'Unable to book token',
          backgroundColor: AppColors.error,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Get.snackbar(
        'Connection Error',
        'Could not reach server: $e',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month, now.day);
    final lastDate = firstDate.add(Duration(days: _advanceDays));
    var initial = _selectedDate.isBefore(firstDate) ||
            _selectedDate.isAfter(lastDate)
        ? firstDate
        : _selectedDate;
    if (!_isDateBookable(initial)) {
      for (var i = 0; i <= _advanceDays; i++) {
        final c = firstDate.add(Duration(days: i));
        if (_isDateBookable(c)) {
          initial = c;
          break;
        }
      }
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
      selectableDayPredicate: _isDateBookable,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  String _getDateSubtitle() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target =
        DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    final diff = target.difference(today).inDays;

    return switch (diff) {
      0 => 'Today',
      1 => 'Tomorrow',
      _ => 'In $diff days',
    };
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final docName = _doctor['name'] ?? 'Doctor';
    final spec = _doctor['specialization'] ?? 'Specialist';
    final hospName = _hospital['name'] ?? 'Hospital';
    final hours = _doctor['availability_hours'] ?? 'OPD Hours';
    final fee = int.tryParse((_doctor['fee'] ?? 0).toString()) ?? 0;
    final paymentMode =
        (_hospital['token_settings']?['payment_mode'] ??
                _hospital['payment_mode'] ??
                'pay_at_hospital')
            .toString();
    final paymentLabel =
        paymentMode == 'online' ? 'Online Payment' : 'Pay at Hospital';
    final myName = _authVm.currentUser.value?['name'] ?? 'Patient';
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));
    final todayOk = _isDateBookable(now);
    final tomorrowOk = _isDateBookable(tomorrow);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 26,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Row(
              children: [
                TurnlyBackButton(dark: true, onTap: () => Get.back()),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Book OPD Token',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Confirm date & patient details',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TurnlyCard(
                    padding: const EdgeInsets.all(16),
                    radius: 20,
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: Text(
                              docName.isNotEmpty
                                  ? docName[0].toUpperCase()
                                  : 'D',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                docName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '$spec · $hospName',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  TurnlyStatusPill(
                                    label: hours,
                                    bg: AppColors.skyBlueBg,
                                    textColor: AppColors.skyBlue,
                                    icon: Icons.access_time_rounded,
                                  ),
                                  if (fee > 0)
                                    TurnlyStatusPill(
                                      label: 'Rs. $fee · $paymentLabel',
                                      bg: AppColors.primaryExtraLight,
                                      textColor: AppColors.primaryDark,
                                      icon: Icons.payments_outlined,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text(
                    'Appointment Date',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Quick mobile date pills (Today / Tomorrow / Custom)
                  Row(
                    children: [
                      Expanded(
                        child: _quickDateChip(
                          label: 'Today',
                          sub: todayOk ? DateFormat('d MMM').format(now) : 'Unavailable',
                          selected: _isSameDay(_selectedDate, now),
                          onTap: todayOk
                              ? () => setState(() => _selectedDate = now)
                              : () => Get.snackbar('Unavailable', 'Doctor is not available today.'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _quickDateChip(
                          label: 'Tomorrow',
                          sub: tomorrowOk ? DateFormat('d MMM').format(tomorrow) : 'Unavailable',
                          selected: _isSameDay(_selectedDate, tomorrow),
                          onTap: tomorrowOk
                              ? () => setState(() => _selectedDate = tomorrow)
                              : () => Get.snackbar('Unavailable', 'Doctor is not available tomorrow.'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _quickDateChip(
                          label: 'Calendar',
                          sub: 'Pick date',
                          selected: !_isSameDay(_selectedDate, now) &&
                              !_isSameDay(_selectedDate, tomorrow),
                          onTap: _pickDate,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  TurnlyCard(
                    onTap: _pickDate,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    radius: 16,
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primaryExtraLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.calendar_today_rounded,
                              size: 18, color: AppColors.primary),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('EEEE, d MMMM yyyy')
                                    .format(_selectedDate),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _getDateSubtitle(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.edit_calendar_outlined,
                            size: 18, color: AppColors.textSecondary),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text(
                    'Who is this token for?',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: _patientOptionCard(
                          icon: Icons.person_outline_rounded,
                          title: 'Myself',
                          subtitle: myName,
                          selected: _isForMyself,
                          onTap: () => setState(() => _isForMyself = true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _patientOptionCard(
                          icon: Icons.family_restroom_rounded,
                          title: 'Family',
                          subtitle: 'Saved member',
                          selected: !_isForMyself,
                          onTap: () => setState(() => _isForMyself = false),
                        ),
                      ),
                    ],
                  ),

                  if (!_isForMyself) ...[
                    const SizedBox(height: 16),
                    Obx(() {
                      if (_patientVm.familyMembers.isEmpty) {
                        return TurnlyCard(
                          padding: const EdgeInsets.all(14),
                          radius: 16,
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'No saved family members yet. Add a member before booking for them.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => Get.toNamed('/family-members'),
                                child: const Text(
                                  'Add',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      return Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: AppColors.softShadow,
                        ),
                        child: DropdownButtonFormField<int>(
                          initialValue: _selectedFamilyMemberId,
                          decoration: InputDecoration(
                            labelText: 'Select family member',
                            filled: true,
                            fillColor: AppColors.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                  color: AppColors.subtleBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                  color: AppColors.subtleBorder),
                            ),
                          ),
                          items: _patientVm.familyMembers
                              .map((member) {
                                final id = int.tryParse(
                                    member['id']?.toString() ?? '');
                                if (id == null) return null;
                                return DropdownMenuItem<int>(
                                  value: id,
                                  child: Text(
                                      '${member['name'] ?? 'Family member'} (${member['relation'] ?? 'Other'})'),
                                );
                              })
                              .whereType<DropdownMenuItem<int>>()
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _selectedFamilyMemberId = value),
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: AppColors.navShadow,
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: _isSubmitting ? null : AppColors.primaryGradient,
                color: _isSubmitting ? Colors.grey.shade300 : null,
                borderRadius: BorderRadius.circular(16),
                boxShadow: _isSubmitting ? null : AppColors.primaryShadow,
              ),
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _confirmBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.2, color: Colors.white),
                      )
                    : const Text(
                        'Confirm Booking',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickDateChip({
    required String label,
    required String sub,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryExtraLight : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.white,
            width: 1.5,
          ),
          boxShadow: AppColors.softShadow,
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: selected ? AppColors.primaryDark : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              style: TextStyle(
                fontSize: 11,
                color: selected
                    ? AppColors.primary
                    : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _patientOptionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return TurnlyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      radius: 18,
      color: selected ? AppColors.primaryExtraLight : AppColors.surface,
      borderColor: selected ? AppColors.primary : null,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 19,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? AppColors.primaryDark
                        : AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
