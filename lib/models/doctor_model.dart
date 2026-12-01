class DoctorScheduleModel {
  final int? id;
  final int doctorId;
  final String dayOfWeek;
  final int shiftIndex;
  final String startTime;
  final String endTime;
  final int slotMinutes;
  final int totalTokens;
  final int walkinReserve;
  final int advanceBookingDays;
  final bool isActive;

  const DoctorScheduleModel({
    this.id,
    required this.doctorId,
    required this.dayOfWeek,
    this.shiftIndex = 1,
    required this.startTime,
    required this.endTime,
    this.slotMinutes = 10,
    this.totalTokens = 24,
    this.walkinReserve = 0,
    this.advanceBookingDays = 3,
    this.isActive = true,
  });

  factory DoctorScheduleModel.fromMap(Map<String, dynamic> map) {
    return DoctorScheduleModel(
      id: int.tryParse((map['id'] ?? '').toString()),
      doctorId: int.tryParse((map['doctor_id'] ?? '').toString()) ?? 0,
      dayOfWeek: (map['day_of_week'] ?? 'Mon').toString(),
      shiftIndex: int.tryParse((map['shift_index'] ?? 1).toString()) ?? 1,
      startTime: (map['start_time'] ?? '09:00').toString(),
      endTime: (map['end_time'] ?? '17:00').toString(),
      slotMinutes: int.tryParse((map['slot_minutes'] ?? 10).toString()) ?? 10,
      totalTokens: int.tryParse((map['total_tokens'] ?? 24).toString()) ?? 24,
      walkinReserve: int.tryParse((map['walkin_reserve'] ?? 0).toString()) ?? 0,
      advanceBookingDays:
          int.tryParse((map['advance_booking_days'] ?? 3).toString()) ?? 3,
      isActive: map['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        'day_of_week': dayOfWeek,
        'shift_index': shiftIndex,
        'start_time': startTime,
        'end_time': endTime,
        'slot_minutes': slotMinutes,
        'total_tokens': totalTokens,
        'walkin_reserve': walkinReserve,
        'advance_booking_days': advanceBookingDays,
      };
}

class DoctorModel {
  final int id;
  final int hospitalId;
  final int? departmentId;
  final String departmentName;
  final String name;
  final String gender;
  final String specialization;
  final String qualification;
  final int? experienceYears;
  final int fee;
  final String pmdcNumber;
  final String about;
  final String photoUrl;
  final String photoBase64;
  final bool isAvailable;
  final String leaveStatus;
  final bool hasSchedule;
  final bool isCompleteForPatients;
  final int dailyTokenLimit;
  final int avgConsultMinutes;
  final List<String> scheduleDays;
  final String? scheduleFrom;
  final String? scheduleTo;
  final String room;
  final List<DoctorScheduleModel> schedules;

  const DoctorModel({
    required this.id,
    required this.hospitalId,
    this.departmentId,
    this.departmentName = '',
    required this.name,
    this.gender = 'Male',
    this.specialization = '',
    this.qualification = '',
    this.experienceYears,
    this.fee = 0,
    this.pmdcNumber = '',
    this.about = '',
    this.photoUrl = '',
    this.photoBase64 = '',
    this.isAvailable = true,
    this.leaveStatus = 'available',
    this.hasSchedule = false,
    this.isCompleteForPatients = false,
    this.dailyTokenLimit = 40,
    this.avgConsultMinutes = 10,
    this.scheduleDays = const [],
    this.scheduleFrom,
    this.scheduleTo,
    this.room = '',
    this.schedules = const [],
  });

  bool get isOnLeave => leaveStatus == 'on_leave' || !isAvailable;

  factory DoctorModel.fromMap(Map<String, dynamic> map) {
    final rawDays = map['schedule_days'];
    final days = rawDays is List
        ? rawDays.map((e) => e.toString()).toList()
        : <String>[];

    final rawSchedules = map['schedules'];
    final parsedSchedules = rawSchedules is List
        ? rawSchedules
            .whereType<Map>()
            .map((e) => DoctorScheduleModel.fromMap(Map<String, dynamic>.from(e)))
            .toList()
        : <DoctorScheduleModel>[];

    final schedCount = int.tryParse((map['schedule_count'] ?? 0).toString()) ?? 0;
    final hasSched = map['has_schedule'] == true ||
        schedCount > 0 ||
        parsedSchedules.isNotEmpty;
    final docFee = int.tryParse((map['fee'] ?? 0).toString()) ?? 0;
    final deptId = int.tryParse((map['department_id'] ?? '').toString());

    return DoctorModel(
      id: int.tryParse((map['id'] ?? map['doctorId'] ?? '').toString()) ?? 0,
      hospitalId:
          int.tryParse((map['hospital_id'] ?? map['hospitalId'] ?? '').toString()) ?? 0,
      departmentId: deptId,
      departmentName: (map['department_name'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      gender: (map['gender'] ?? 'Male').toString(),
      specialization: (map['specialization'] ?? '').toString(),
      qualification: (map['qualification'] ?? '').toString(),
      experienceYears: int.tryParse((map['experience_years'] ?? '').toString()),
      fee: docFee,
      pmdcNumber: (map['pmdc_number'] ?? '').toString(),
      about: (map['about'] ?? '').toString(),
      photoUrl: (map['photo_url'] ?? '').toString(),
      photoBase64: (map['photo_base64'] ?? '').toString(),
      isAvailable: map['is_available'] ?? true,
      leaveStatus: (map['leave_status'] ?? 'available').toString(),
      hasSchedule: hasSched,
      isCompleteForPatients: map['is_complete_for_patients'] == true ||
          (deptId != null && docFee > 0 && hasSched),
      dailyTokenLimit:
          int.tryParse((map['daily_token_limit'] ?? 40).toString()) ?? 40,
      avgConsultMinutes:
          double.tryParse((map['avg_consult_minutes'] ?? 10).toString())?.round() ?? 10,
      scheduleDays: days,
      scheduleFrom: map['schedule_from']?.toString(),
      scheduleTo: map['schedule_to']?.toString(),
      room: (map['room'] ?? '').toString(),
      schedules: parsedSchedules,
    );
  }
}
