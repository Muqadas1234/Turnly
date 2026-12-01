class DepartmentModel {
  final String departmentId;
  final String hospitalId;
  final String? masterDepartmentId;
  final String name;
  final String description;
  final int dailyTokenLimit;
  final bool isActive;
  final String approvalStatus;
  final int doctorCount;
  final String iconKey;

  const DepartmentModel({
    required this.departmentId,
    required this.hospitalId,
    this.masterDepartmentId,
    required this.name,
    this.description = '',
    this.dailyTokenLimit = 50,
    this.isActive = true,
    this.approvalStatus = 'approved',
    this.doctorCount = 0,
    this.iconKey = 'general',
  });

  bool get isPendingApproval => approvalStatus == 'pending';

  factory DepartmentModel.fromMap(Map<String, dynamic> map) {
    return DepartmentModel(
      departmentId: (map['departmentId'] ?? map['id'] ?? '').toString(),
      hospitalId: (map['hospitalId'] ?? map['hospital_id'] ?? '').toString(),
      masterDepartmentId: map['master_department_id']?.toString(),
      name: (map['name'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      dailyTokenLimit: int.tryParse((map['dailyTokenLimit'] ?? map['daily_token_limit'] ?? 50).toString()) ?? 50,
      isActive: map['isActive'] ?? map['is_active'] ?? true,
      approvalStatus: (map['approval_status'] ?? map['approvalStatus'] ?? 'approved').toString(),
      doctorCount: int.tryParse((map['doctorCount'] ?? map['doctor_count'] ?? 0).toString()) ?? 0,
      iconKey: (map['iconKey'] ?? map['icon_key'] ?? 'general').toString(),
    );
  }

  DepartmentModel copyWith({
    String? departmentId,
    String? hospitalId,
    String? masterDepartmentId,
    String? name,
    String? description,
    int? dailyTokenLimit,
    bool? isActive,
    String? approvalStatus,
    int? doctorCount,
    String? iconKey,
  }) {
    return DepartmentModel(
      departmentId: departmentId ?? this.departmentId,
      hospitalId: hospitalId ?? this.hospitalId,
      masterDepartmentId: masterDepartmentId ?? this.masterDepartmentId,
      name: name ?? this.name,
      description: description ?? this.description,
      dailyTokenLimit: dailyTokenLimit ?? this.dailyTokenLimit,
      isActive: isActive ?? this.isActive,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      doctorCount: doctorCount ?? this.doctorCount,
      iconKey: iconKey ?? this.iconKey,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'departmentId': departmentId,
      'hospital_id': hospitalId,
      'master_department_id': masterDepartmentId,
      'name': name,
      'description': description,
      'daily_token_limit': dailyTokenLimit,
      'is_active': isActive,
      'approval_status': approvalStatus,
      'doctor_count': doctorCount,
      'icon_key': iconKey,
    };
  }
}

/// Approved department template from Admin's master list.
class MasterDepartmentModel {
  final int id;
  final String name;
  final String iconKey;
  final bool alreadyAdded;

  const MasterDepartmentModel({
    required this.id,
    required this.name,
    this.iconKey = 'general',
    this.alreadyAdded = false,
  });

  factory MasterDepartmentModel.fromMap(Map<String, dynamic> map) {
    return MasterDepartmentModel(
      id: int.tryParse((map['id'] ?? '').toString()) ?? 0,
      name: (map['name'] ?? '').toString(),
      iconKey: (map['icon_key'] ?? map['iconKey'] ?? 'general').toString(),
      alreadyAdded: map['already_added'] == true || map['alreadyAdded'] == true,
    );
  }
}
