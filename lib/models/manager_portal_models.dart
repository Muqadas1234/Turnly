/// Doctor leave entry blocking patient bookings on [leaveDate].
class DoctorLeaveModel {
  final int id;
  final int hospitalId;
  final int doctorId;
  final String doctorName;
  final String leaveDate;
  final String reason;

  const DoctorLeaveModel({
    required this.id,
    required this.hospitalId,
    required this.doctorId,
    this.doctorName = '',
    required this.leaveDate,
    this.reason = '',
  });

  factory DoctorLeaveModel.fromMap(Map<String, dynamic> map) {
    return DoctorLeaveModel(
      id: int.tryParse((map['id'] ?? '').toString()) ?? 0,
      hospitalId: int.tryParse((map['hospital_id'] ?? '').toString()) ?? 0,
      doctorId: int.tryParse((map['doctor_id'] ?? '').toString()) ?? 0,
      doctorName: (map['doctor_name'] ?? '').toString(),
      leaveDate: _normalizeIsoDate(map['leave_date']),
      reason: (map['reason'] ?? '').toString(),
    );
  }
}

/// Hospital-wide holiday blocking all token bookings on [holidayDate].
class HospitalHolidayModel {
  final int id;
  final int hospitalId;
  final String holidayDate;
  final String title;

  const HospitalHolidayModel({
    required this.id,
    required this.hospitalId,
    required this.holidayDate,
    this.title = '',
  });

  factory HospitalHolidayModel.fromMap(Map<String, dynamic> map) {
    return HospitalHolidayModel(
      id: int.tryParse((map['id'] ?? '').toString()) ?? 0,
      hospitalId: int.tryParse((map['hospital_id'] ?? '').toString()) ?? 0,
      holidayDate: _normalizeIsoDate(map['holiday_date']),
      title: (map['title'] ?? '').toString(),
    );
  }
}

/// Hospital booking rules and preferences configured in Manager Settings.
class TokenSettingsModel {
  final bool bookingEnabled;
  final bool allowPatientCancel;
  final int cancelCutoffMinutes;
  final String paymentMode;
  final String language;

  const TokenSettingsModel({
    this.bookingEnabled = true,
    this.allowPatientCancel = true,
    this.cancelCutoffMinutes = 60,
    this.paymentMode = 'pay_at_hospital',
    this.language = 'en',
  });

  factory TokenSettingsModel.fromMap(Map<String, dynamic> map) {
    return TokenSettingsModel(
      bookingEnabled: map['booking_enabled'] ?? true,
      allowPatientCancel: map['allow_patient_cancel'] ?? true,
      cancelCutoffMinutes:
          int.tryParse((map['cancel_cutoff_minutes'] ?? 60).toString()) ?? 60,
      paymentMode: (map['payment_mode'] ?? 'pay_at_hospital').toString(),
      language: (map['language'] ?? 'en').toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'booking_enabled': bookingEnabled,
        'allow_patient_cancel': allowPatientCancel,
        'cancel_cutoff_minutes': cancelCutoffMinutes,
        'payment_mode': paymentMode,
        'language': language,
      };
}

String _normalizeIsoDate(dynamic value) {
  final raw = (value ?? '').toString().trim();
  if (raw.length >= 10) return raw.substring(0, 10);
  return raw;
}
