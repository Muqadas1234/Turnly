import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/custom_text_field.dart';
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

  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _ageC = TextEditingController();
  final _phoneC = TextEditingController();
  final _diseaseC = TextEditingController();

  Map<String, dynamic> _doctor = {};
  Map<String, dynamic> _hospital = {};
  int _hospitalId = 0;

  DateTime _selectedDate = DateTime.now();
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

    final user = _authVm.currentUser.value;
    if (user != null) {
      _nameC.text = (user['name'] ?? '').toString();
      _phoneC.text = (user['phone'] ?? '').toString();
    }

    _selectedDate = DateTime.now();
    for (var i = 0; i <= _advanceDays; i++) {
      final candidate = DateTime.now().add(Duration(days: i));
      if (_isDateBookable(candidate)) {
        _selectedDate = candidate;
        break;
      }
    }
  }

  @override
  void dispose() {
    _nameC.dispose();
    _ageC.dispose();
    _phoneC.dispose();
    _diseaseC.dispose();
    super.dispose();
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
    if (!_formKey.currentState!.validate()) return;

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

    setState(() => _isSubmitting = true);

    try {
      final response = await ApiService.bookToken(
        doctorId: docId,
        date: DateFormat('yyyy-MM-dd').format(_selectedDate),
        patientName: _nameC.text.trim(),
        patientAge: int.tryParse(_ageC.text.trim()),
        patientPhone: _phoneC.text.trim(),
        notes: _diseaseC.text.trim(),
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
      0 => 'Today • Tap to change date',
      1 => 'Tomorrow • Tap to change date',
      _ => 'In $diff days • Tap to change date',
    };
  }

  @override
  Widget build(BuildContext context) {
    final docName = (_doctor['name'] ?? 'Doctor').toString();
    final spec = (_doctor['specialization'] ?? 'Specialist').toString();
    final hospName = (_hospital['name'] ?? 'Hospital').toString();
    final hours = (_doctor['availability_hours'] ?? 'OPD Hours').toString();
    final fee = int.tryParse((_doctor['fee'] ?? 0).toString()) ?? 0;
    final paymentMode =
        (_hospital['token_settings']?['payment_mode'] ??
                _hospital['payment_mode'] ??
                'pay_at_hospital')
            .toString();
    final paymentLabel =
        paymentMode == 'online' ? 'Online Payment' : 'Pay at Hospital';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 26,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Row(
              children: [
                TurnlyBackButton(dark: true, onTap: () => Get.back()),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Book OPD Token',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Select date & enter patient details',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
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
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Doctor summary card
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
                                  docName.startsWith('Dr.')
                                      ? docName
                                      : 'Dr. $docName',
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
                                const SizedBox(height: 8),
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
                    const SizedBox(height: 18),

                    const Text(
                      'Appointment Date',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),

                    TurnlyCard(
                      onTap: _pickDate,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      radius: 16,
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.primaryExtraLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.calendar_today_rounded,
                                size: 19, color: AppColors.primary),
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
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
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
                              size: 20, color: AppColors.primary),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    const Text(
                      'Patient Details',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),

                    TurnlyCard(
                      padding: const EdgeInsets.all(16),
                      radius: 18,
                      child: Column(
                        children: [
                          CustomTextField(
                            controller: _nameC,
                            label: 'Patient Name',
                            hint: 'Enter full name',
                            prefixIcon: Icons.person_outline_rounded,
                            textCapitalization: TextCapitalization.words,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Patient name is required'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: CustomTextField(
                                  controller: _ageC,
                                  label: 'Age',
                                  hint: '28',
                                  keyboardType: TextInputType.number,
                                  validator: (v) {
                                    final n = int.tryParse((v ?? '').trim());
                                    if (n == null || n <= 0 || n > 120) {
                                      return 'Valid age';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 3,
                                child: CustomTextField(
                                  controller: _phoneC,
                                  label: 'Phone Number',
                                  hint: '0300-1234567',
                                  keyboardType: TextInputType.phone,
                                  prefixIcon: Icons.phone_outlined,
                                  validator: (v) =>
                                      (v == null || v.trim().length < 7)
                                          ? 'Enter phone'
                                          : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          CustomTextField(
                            controller: _diseaseC,
                            label: 'Disease / Symptoms (Optional)',
                            hint: 'e.g., Fever, headache since 2 days',
                            prefixIcon: Icons.notes_rounded,
                            textInputAction: TextInputAction.done,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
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
}
