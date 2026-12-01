import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/patient_viewmodel.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/mobile_ui.dart';
import 'token_confirmation_view.dart';

/// 2-Step Patient Booking Flow matching Screens 4 & 5:
/// Step 1 of 2: Doctor Profile, Timing, Single Date Picker & Live Next Token Preview
/// Step 2 of 2: Patient Details (Name, Age, Gender, Phone, Optional Problem) -> Confirm Booking
class BookingView extends StatefulWidget {
  const BookingView({super.key});

  @override
  State<BookingView> createState() => _BookingViewState();
}

class _BookingViewState extends State<BookingView> {
  final AuthViewModel _authVm = Get.find<AuthViewModel>();
  final PatientViewModel _patientVm = Get.find<PatientViewModel>();

  int _step = 1; // 1 = Doctor & Date, 2 = Patient Details
  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _ageC = TextEditingController();
  final _phoneC = TextEditingController();
  final _diseaseC = TextEditingController();
  String _gender = 'Male';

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

  Uint8List? _decodeDocPhoto(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final clean = raw.contains(',') ? raw.split(',').last : raw;
      return base64Decode(clean);
    } catch (_) {
      return null;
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
        patientGender: _gender,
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

  @override
  Widget build(BuildContext context) {
    final rawName = (_doctor['name'] ?? 'Doctor').toString();
    final docName = rawName.startsWith('Dr.') ? rawName : 'Dr. $rawName';
    final hospName = (_hospital['name'] ?? 'Hospital').toString();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TurnlyHeroHeader(
            bottomRadius: 28,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Row(
              children: [
                TurnlyBackButton(
                  dark: true,
                  onTap: () {
                    if (_step == 2) {
                      setState(() => _step = 1);
                    } else {
                      Get.back();
                    }
                  },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _step == 1 ? hospName : 'Step 2 of 2',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _step == 1 ? docName : 'Patient Details',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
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
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              child: _step == 1 ? _buildStep1DoctorAndDate() : _buildStep2PatientForm(),
            ),
          ),

          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: AppColors.navShadow,
      ),
      child: SafeArea(
        top: false,
        child: _step == 1
            ? CustomButton(
                label: 'Book Token',
                onPressed: () {
                  if (!_isDateBookable(_selectedDate)) {
                    Get.snackbar(
                      'Select valid date',
                      'Doctor is unavailable on the selected date.',
                      backgroundColor: Colors.orange.shade50,
                      colorText: Colors.orange.shade900,
                    );
                    return;
                  }
                  setState(() => _step = 2);
                },
                icon: Icons.arrow_forward_rounded,
              )
            : Row(
                children: [
                  SizedBox(
                    height: 54,
                    child: OutlinedButton(
                      onPressed:
                          _isSubmitting ? null : () => setState(() => _step = 1),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                      ),
                      child: const Text('Back'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: CustomButton(
                      label: 'Confirm Booking',
                      isLoading: _isSubmitting,
                      onPressed: _confirmBooking,
                      icon: Icons.check_circle_outline_rounded,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ---------------- STEP 1: DOCTOR & SINGLE DATE PICKER ----------------
  Widget _buildStep1DoctorAndDate() {
    final dept = (_doctor['department_name'] ?? _doctor['specialization'] ?? 'Specialist').toString();
    final qual = (_doctor['qualification'] ?? '').toString();
    final exp = int.tryParse((_doctor['experience_years'] ?? 0).toString()) ?? 0;
    final fee = int.tryParse((_doctor['fee'] ?? 0).toString()) ?? 0;
    final hours = (_doctor['availability_hours'] ?? 'Mon–Sat · OPD Hours').toString();
    final issued = int.tryParse((_doctor['tokens_issued'] ?? 0).toString()) ?? 0;
    final left = int.tryParse((_doctor['tokens_left'] ?? 0).toString()) ?? 0;
    final photoBytes = _decodeDocPhoto(_doctor['photo_base64']?.toString());
    final rawName = (_doctor['name'] ?? 'Doctor').toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Doctor Profile Card
        TurnlyCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primaryExtraLight,
                backgroundImage:
                    photoBytes != null ? MemoryImage(photoBytes) : null,
                child: photoBytes == null
                    ? Text(
                        rawName.isNotEmpty ? rawName[0].toUpperCase() : 'D',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dept,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (qual.isNotEmpty) qual,
                        if (exp > 0) '$exp years experience',
                      ].join(' · ').ifEmpty('Experienced Specialist'),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (fee > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Fee: Rs. $fee',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Timing Card
        TurnlyCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Timing',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                hours,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        const Text(
          'Choose Date',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),

        TurnlyCard(
          onTap: _pickDate,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryExtraLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.calendar_today_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, d MMMM yyyy').format(_selectedDate),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Tap to open calendar',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Green Next Token Availability Box
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF7EF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFC2E7D0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Next token: #${issued + 1}',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0E6B47),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                left > 0
                    ? '$left tokens left for patients'
                    : 'Queue availability confirmed on booking',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF1F7A57),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Center(
          child: Text(
            'Please reach the hospital 15 minutes before your turn.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------- STEP 2: PATIENT DETAILS FORM ----------------
  Widget _buildStep2PatientForm() {
    final rawName = (_doctor['name'] ?? 'Doctor').toString();
    final docName = rawName.startsWith('Dr.') ? rawName : 'Dr. $rawName';
    final hospName = (_hospital['name'] ?? 'Hospital').toString();
    final fee = int.tryParse((_doctor['fee'] ?? 0).toString()) ?? 0;
    final paymentMode =
        (_hospital['token_settings']?['payment_mode'] ??
                _hospital['payment_mode'] ??
                'pay_at_hospital')
            .toString();
    final dateStr = DateFormat('EEE, d MMM').format(_selectedDate);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top compact visit summary
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primaryExtraLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$docName · $hospName',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    dateStr,
                    if (fee > 0) 'Fee Rs. $fee',
                  ].join(' · '),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          TurnlyCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomTextField(
                  controller: _nameC,
                  label: 'Patient name',
                  hint: 'Bilal Hussain',
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Patient name is required'
                      : null,
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 96,
                      child: CustomTextField(
                        controller: _ageC,
                        label: 'Age',
                        hint: '35',
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          final n = int.tryParse((v ?? '').trim());
                          return (n == null || n <= 0 || n > 120)
                              ? 'Valid age'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Gender',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: ['Male', 'Female'].map((g) {
                              final selected = _gender == g;
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                      right: g == 'Male' ? 8 : 0),
                                  child: InkWell(
                                    onTap: () => setState(() => _gender = g),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      height: 50,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppColors.primary
                                            : const Color(0xFFF3F6F9),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Center(
                                        child: Text(
                                          g,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: selected
                                                ? Colors.white
                                                : AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _phoneC,
                  label: 'Phone number',
                  hint: '0300-1234567',
                  keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.trim().length < 7)
                      ? 'Enter a valid phone number'
                      : null,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Token updates will be sent here',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _diseaseC,
                  label: 'Problem / Disease (Optional)',
                  hint: 'e.g., Chest pain or fever',
                  textInputAction: TextInputAction.done,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              fee > 0
                  ? (paymentMode == 'online'
                      ? 'Payment: Pay Rs. $fee online.'
                      : 'Payment: Pay Rs. $fee at the hospital.')
                  : 'Payment: Pay at the hospital reception.',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension _FallbackStr on String {
  String ifEmpty(String fallback) => trim().isEmpty ? fallback : this;
}
