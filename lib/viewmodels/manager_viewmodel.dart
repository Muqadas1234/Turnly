import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/department_model.dart';
import '../models/doctor_model.dart';
import '../models/hospital_model.dart';
import '../models/manager_portal_models.dart';
import '../services/api_service.dart';
import '../services/manager_api.dart';
import '../utils/routes.dart';

/// ViewModel for the manager screens: holds state (Rx) and business logic.
class ManagerViewModel extends GetxController {
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  Timer? _statusTimer;

  // --- Manager Dashboard Live Stats & Queues ---
  final tokensToday = 0.obs;
  final inQueueNow = 0.obs;
  final patientsServed = 0.obs;
  final avgConsultationMins = 0.obs;
  final todayQueues = <Map<String, dynamic>>[].obs;
  final todayTokens = <Map<String, dynamic>>[].obs;
  final isDashboardLoading = false.obs;

  int _dashboardInt(dynamic value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;

  Future<void> fetchDashboard({String? date}) async {
    isDashboardLoading.value = true;
    try {
      final response = await ApiService.getManagerDashboard(date: date);
      if (response['success'] == true) {
        // Backend: GET /api/queue/stats -> { success, stats: { tokens_issued, in_queue,
        // served, avg_consult_minutes, doctors: [...] } }
        final raw = response['stats'] is Map
            ? Map<String, dynamic>.from(response['stats'] as Map)
            : <String, dynamic>{};
        tokensToday.value = _dashboardInt(raw['tokens_issued']);
        inQueueNow.value = _dashboardInt(raw['in_queue']);
        patientsServed.value = _dashboardInt(raw['served']);
        avgConsultationMins.value = _dashboardInt(raw['avg_consult_minutes']);
        final queueData = raw['doctors'];
        if (queueData is List) {
          todayQueues.assignAll(
            queueData.whereType<Map>().map(
              (item) => Map<String, dynamic>.from(item),
            ),
          );
        } else {
          todayQueues.clear();
        }
        final tokensData = raw['tokens'];
        if (tokensData is List) {
          todayTokens.assignAll(
            tokensData.whereType<Map>().map(
              (item) => Map<String, dynamic>.from(item),
            ),
          );
        } else {
          todayTokens.clear();
        }
        errorMessage.value = '';
      } else {
        errorMessage.value =
            response['message']?.toString() ??
            'Dashboard data could not be loaded.';
      }
    } catch (e) {
      errorMessage.value = 'Could not load live dashboard data: $e';
    } finally {
      isDashboardLoading.value = false;
    }
  }

  void startStatusPolling() {
    if (_statusTimer != null && _statusTimer!.isActive) return;
    _statusTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      await _checkStatusSilently();
    });
  }

  void stopStatusPolling() {
    _statusTimer?.cancel();
    _statusTimer = null;
  }

  Future<void> _checkStatusSilently() async {
    try {
      final response = await ApiService.getMyHospital();
      final rawHospital = response['hospital'] ?? response['data'];
      if (response['success'] == true && rawHospital is Map) {
        final hosp = HospitalModel.fromMap(
          Map<String, dynamic>.from(rawHospital),
        );
        final newStatus = hosp.status.trim().toLowerCase();
        currentHospital.value = hosp;

        if (newStatus != 'pending' && newStatus.isNotEmpty) {
          stopStatusPolling();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _routeBasedOnHospital(hosp);
          });
        }
      }
    } catch (_) {}
  }

  void _routeBasedOnHospital(HospitalModel hosp) {
    final status = hosp.status.trim().toLowerCase();
    if (status == 'approved') {
      stopStatusPolling();
      if (!hosp.setupCompleted) {
        Get.offAllNamed(AppRoutes.setupWizard);
      } else {
        Get.offAllNamed(AppRoutes.managerDashboard);
      }
    } else if (status == 'rejected') {
      stopStatusPolling();
      isResubmitting.value = true;
      prefillFromHospital(hosp);
      Get.offAllNamed(AppRoutes.registrationRejected);
    } else if (status == 'suspended') {
      stopStatusPolling();
      Get.offAllNamed(AppRoutes.hospitalSuspended);
    } else if (status == 'pending') {
      Get.offAllNamed(AppRoutes.pendingApproval);
      startStatusPolling();
    } else {
      Get.offAllNamed(AppRoutes.registrationForm);
    }
  }

  // --- Hospital Registration (Steps 1-4) ---
  final currentStep = 1.obs;
  final isResubmitting = false.obs;

  // Step 1: Hospital details
  final hospitalNameC = TextEditingController();
  final hospitalType = 'Private'.obs;
  final cityC = TextEditingController();
  final addressC = TextEditingController();
  final opdTimingsC = TextEditingController();

  // Step 2 (M6): Manager details
  final managerNameC = TextEditingController();
  final managerEmailC = TextEditingController();
  final managerPhoneC = TextEditingController();
  final managerDesignation = 'Medical Superintendent'.obs;
  final isAuthorizedConfirmed = false.obs;

  static const List<String> hospitalTypes = [
    'Private',
    'Government',
    'Trust / NGO',
  ];

  static const List<String> designations = [
    'Medical Superintendent',
    'Hospital Director',
    'Operations Manager',
    'Administrator',
  ];

  // Step 3 (M7): Logo & verification documents
  final logoFileName = ''.obs;
  final logoFileSize = ''.obs;
  final logoUrl = ''.obs;
  final logoBase64 = ''.obs;

  final licenseDocName = ''.obs;
  final licenseDocSize = ''.obs;
  final licenseDocUrl = ''.obs;
  final documentBase64 = ''.obs;
  final documentType = 'application/pdf'.obs;

  final certificateDocName = ''.obs;
  final certificateDocSize = ''.obs;
  final certificateDocUrl = ''.obs;
  final certificateBase64 = ''.obs;
  final certificateDataType = 'application/pdf'.obs;

  // Step 4 (M8): Review & submit
  final isTermsConfirmed = false.obs;

  // --- Current Hospital Status (M9 Rejected / M11 Suspended) ---
  final currentHospital = Rxn<HospitalModel>();

  // --- Manage Departments (M10) ---
  final departments = <DepartmentModel>[].obs;
  final departmentSearchQuery = ''.obs;

  List<DepartmentModel> get filteredDepartments {
    final q = departmentSearchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return departments;
    return departments.where((d) => d.name.toLowerCase().contains(q)).toList();
  }

  @override
  void onInit() {
    super.onInit();
    prefillManagerFromAuth();
    ever(currentHospital, (hosp) {
      if (hosp != null && hosp.status.trim().toLowerCase() == 'pending') {
        startStatusPolling();
      }
    });
  }

  /// Pre-fills the manager contact fields from the logged-in account.
  void prefillManagerFromAuth() {
    ApiService.getUserData().then((user) {
      if (user == null) return;
      final email = user['email']?.toString() ?? '';
      final name = user['name']?.toString() ?? '';
      if (email.isNotEmpty && managerEmailC.text.isEmpty) {
        managerEmailC.text = email;
      }
      if (name.isNotEmpty && managerNameC.text.isEmpty) {
        managerNameC.text = name;
      }
    });
  }

  /// Called on logout so the next account never sees the previous manager's data.
  void resetSession() {
    stopStatusPolling();
    currentHospital.value = null;
    isResubmitting.value = false;
    hospitalNameC.clear();
    cityC.clear();
    addressC.clear();
    opdTimingsC.clear();
    managerNameC.clear();
    managerEmailC.clear();
    managerPhoneC.clear();
    departments.clear();
    masterDepartments.clear();
    doctors.clear();
    doctorWarnings.clear();
    doctorLeaves.clear();
    hospitalHolidays.clear();
    totalDoctors.value = 0;
    totalDepartments.value = 0;
    summaryTodaysTokens.value = 0;
    doctorsOnLeaveToday.value = 0;
  }

  @override
  void onClose() {
    stopStatusPolling();
    hospitalNameC.dispose();
    cityC.dispose();
    addressC.dispose();
    opdTimingsC.dispose();
    managerNameC.dispose();
    managerEmailC.dispose();
    managerPhoneC.dispose();
    super.onClose();
  }

  // --- Live Status Polling (Pending -> Approved / Rejected) ---
  // void startStatusPolling() {
  // stopStatusPolling();
  // _statusTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
  // await _checkStatusSilently();
  // });
  // }

  // void stopStatusPolling() {
  // _statusTimer?.cancel();
  // _statusTimer = null;
  // }

  // Future<void> _checkStatusSilently() async {
  // try {
  // final response = await ApiService.getMyHospital();
  // final rawHospital = response['hospital'] ?? response['data'];
  // if (response['success'] == true && rawHospital is Map) {
  // final hosp = HospitalModel.fromMap(
  // Map<String, dynamic>.from(rawHospital),
  // );
  // final previousStatus = currentHospital.value?.status.trim().toLowerCase();
  // final newStatus = hosp.status.trim().toLowerCase();
  //
  // currentHospital.value = hosp;
  //
  // // Agar status pending se badal kar approved/rejected/suspended ho jaye
  // if (newStatus != 'pending' && newStatus != previousStatus) {
  // stopStatusPolling();
  // WidgetsBinding.instance.addPostFrameCallback((_) {
  // _routeBasedOnHospital(hosp);
  // });
  // }
  // }
  // } catch (_) {
  // // Silent retry on next tick
  // }
  // }

  // void _routeBasedOnHospital(HospitalModel hosp) {
  // final status = hosp.status.trim().toLowerCase();
  // if (status == 'rejected') {
  // isResubmitting.value = true;
  // prefillFromHospital(hosp);
  // Get.offAllNamed(AppRoutes.registrationRejected);
  // } else if (status == 'suspended') {
  // Get.offAllNamed(AppRoutes.hospitalSuspended);
  // } else if (status == 'pending') {
  // Get.offAll(() => const PendingApprovalView());
  // startStatusPolling();
  // } else if (status == 'approved') {
  // Get.offAllNamed(AppRoutes.managerDashboard);
  // } else {
  // Get.offAllNamed(AppRoutes.registrationForm);
  // }
  // }

  void goToStep(int step) {
    if (step >= 1 && step <= 4) {
      currentStep.value = step;
    }
  }

  void nextStep() {
    if (currentStep.value < 4) {
      currentStep.value += 1;
    }
  }

  void previousStep() {
    if (currentStep.value > 1) {
      currentStep.value -= 1;
    } else {
      Get.back();
    }
  }

  void attachLogo({
    required String name,
    required String size,
    String url = '',
    String base64 = '',
  }) {
    logoFileName.value = name;
    logoFileSize.value = size;
    logoUrl.value = url;
    logoBase64.value = base64;
  }

  void attachLicense({
    required String name,
    required String size,
    String url = '',
    String base64 = '',
    String mimeType = 'application/pdf',
  }) {
    licenseDocName.value = name;
    licenseDocSize.value = size;
    licenseDocUrl.value = url;
    documentBase64.value = base64;
    documentType.value = mimeType;
  }

  void attachCertificate({
    required String name,
    required String size,
    String url = '',
    String base64 = '',
    String mimeType = 'application/pdf',
  }) {
    certificateDocName.value = name;
    certificateDocSize.value = size;
    certificateDocUrl.value = url;
    certificateBase64.value = base64;
    certificateDataType.value = mimeType;
  }

  void prefillFromHospital(HospitalModel hospital) {
    hospitalNameC.text = hospital.name;
    if (hospitalTypes.contains(hospital.hospitalType)) {
      hospitalType.value = hospital.hospitalType;
    }
    cityC.text = hospital.city;
    addressC.text = hospital.address;
    opdTimingsC.text = hospital.opdTimings.isNotEmpty
        ? hospital.opdTimings
        : '9:00 AM - 8:00 PM';

    if (hospital.managerName.isNotEmpty) {
      managerNameC.text = hospital.managerName;
    }
    if (hospital.managerEmail.isNotEmpty) {
      managerEmailC.text = hospital.managerEmail;
    }
    if (hospital.managerPhone.isNotEmpty) {
      managerPhoneC.text = hospital.managerPhone;
    }
    if (designations.contains(hospital.managerDesignation)) {
      managerDesignation.value = hospital.managerDesignation;
    }

    licenseDocName.value = hospital.licenseDocName;
    licenseDocSize.value = hospital.licenseDocSize;
    licenseDocUrl.value = hospital.licenseDocUrl;
    certificateDocName.value = hospital.certificateDocName;
    certificateDocSize.value = hospital.certificateDocSize;
    certificateDocUrl.value = hospital.certificateDocUrl;
    logoUrl.value = hospital.logoUrl;
  }

  Future<void> submitRegistration() async {
    if (isLoading.value) return;
    if (!isTermsConfirmed.value || !isAuthorizedConfirmed.value) {
      Get.snackbar(
        'Confirmation required',
        'Confirm that you are authorized and that the submitted information is accurate.',
      );
      return;
    }

    final name = hospitalNameC.text.trim();
    final city = cityC.text.trim();
    final address = addressC.text.trim();
    final managerName = managerNameC.text.trim();
    final managerEmail = managerEmailC.text.trim();
    if (name.isEmpty ||
        city.isEmpty ||
        address.isEmpty ||
        managerName.isEmpty ||
        managerEmail.isEmpty ||
        !GetUtils.isEmail(managerEmail)) {
      Get.snackbar(
        'Missing information',
        'Please complete hospital name, city, address, manager name and a valid manager email.',
      );
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';
    try {
      final payload = <String, dynamic>{
        'name': name,
        'hospital_type': hospitalType.value,
        'city': city,
        'address': address,
        'phone': managerPhoneC.text.trim(),
        'email': managerEmail,
        'opd_timings': opdTimingsC.text.trim(),
        'logo_url': logoUrl.value,
        'manager_name': managerName,
        'manager_email': managerEmail,
        'manager_phone': managerPhoneC.text.trim(),
        'manager_designation': managerDesignation.value,
        'license_doc_name': licenseDocName.value,
        'license_doc_size': licenseDocSize.value,
        'license_doc_url': licenseDocUrl.value,
        'certificate_doc_name': certificateDocName.value,
        'certificate_doc_size': certificateDocSize.value,
        'certificate_doc_url': certificateDocUrl.value,
        // Binary documents (stored as BYTEA by the backend)
        'logo_base64': logoBase64.value.isNotEmpty ? logoBase64.value : null,
        'logo_name': logoFileName.value.isNotEmpty ? logoFileName.value : null,
        'document_base64': documentBase64.value.isNotEmpty
            ? documentBase64.value
            : null,
        'document_name': licenseDocName.value.isNotEmpty
            ? licenseDocName.value
            : null,
        'document_type': documentType.value,
        'certificate_base64': certificateBase64.value.isNotEmpty
            ? certificateBase64.value
            : null,
        'certificate_data_type': certificateDataType.value,
      };

      final response = isResubmitting.value
          ? await ApiService.resubmitHospital(payload)
          : await ApiService.registerHospital(payload);
      if (response['success'] != true) {
        errorMessage.value =
            (response['message'] ?? 'Registration submission failed')
                .toString();
        Get.snackbar('Submission failed', errorMessage.value);
        return;
      }

      final hospital = response['hospital'] ?? response['data'];
      if (hospital is Map) {
        currentHospital.value = HospitalModel.fromMap(
          Map<String, dynamic>.from(hospital),
        );
      }
      isResubmitting.value = false;
      Get.offAllNamed(AppRoutes.pendingApproval);
      startStatusPolling();
    } catch (e) {
      errorMessage.value =
          'Unable to submit registration. Check your connection and try again.';
      Get.snackbar('Network error', errorMessage.value);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMyHospital({bool routeByStatus = false}) async {
    isLoading.value = true;
    try {
      final response = await ApiService.getMyHospital();
      final rawHospital = response['hospital'] ?? response['data'];

      if (response['success'] == true && rawHospital is Map) {
        final hosp = HospitalModel.fromMap(
          Map<String, dynamic>.from(rawHospital),
        );
        currentHospital.value = hosp;
        if (routeByStatus) {
          _routeBasedOnHospital(hosp);
        }
      } else if (routeByStatus) {
        currentHospital.value = null;
        currentStep.value = 1;
        Get.offAllNamed(AppRoutes.registrationForm);
      }
    } catch (_) {
      // Keep current state if offline
    } finally {
      isLoading.value = false;
    }
  }

  Future loadDepartments() async {
    isLoading.value = true;
    try {
      final response = await ApiService.getDepartments(
        search: departmentSearchQuery.value,
      );
      if (response['success'] == true && response['departments'] is List) {
        final list = (response['departments'] as List)
            .whereType()
            .map((e) => DepartmentModel.fromMap(Map<String, dynamic>.from(e)))
            .toList();
        departments.assignAll(list);
      }
    } catch (_) {
      // Keep local list if offline
    } finally {
      isLoading.value = false;
    }
  }

  Future toggleDepartment(DepartmentModel dept, bool value) async {
    final index = departments.indexWhere(
      (d) => d.departmentId == dept.departmentId,
    );
    if (index != -1) {
      departments[index] = dept.copyWith(isActive: value);
    }
    try {
      final response = await ApiService.toggleDepartment(
        dept.departmentId,
        isActive: value,
      );
      if (response['success'] != true && index != -1) {
        departments[index] = dept;
        Get.snackbar(
          'Error',
          response['message'] ?? 'Failed to update department',
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade800,
        );
      }
    } catch (_) {
      if (index != -1) departments[index] = dept;
      Get.snackbar('Network error', 'Department status could not be updated.');
    }
  }

  Future addDepartment({
    required String name,
    String description = '',
    int dailyTokenLimit = 50,
    String iconKey = 'general',
  }) async {
    isLoading.value = true;
    try {
      final response = await ApiService.createDepartment({
        'name': name.trim(),
        'description': description.trim(),
        'daily_token_limit': dailyTokenLimit,
        'is_active': true,
        'icon_key': iconKey,
      });
      if (response['success'] == true && response['department'] is Map) {
        final created = DepartmentModel.fromMap(
          Map<String, dynamic>.from(response['department'] as Map),
        );
        departments.add(created);
        Get.back();
        Get.snackbar(
          'Added',
          '${created.name} department added',
          backgroundColor: Colors.green.shade50,
          colorText: Colors.green.shade800,
        );
      } else {
        Get.snackbar(
          'Error',
          response['message'] ?? 'Department could not be created',
        );
      }
    } catch (_) {
      Get.snackbar(
        'Network error',
        'Department could not be created. Please try again.',
      );
    } finally {
      isLoading.value = false;
    }
  }

  // =========================================================================
  // REDESIGNED MANAGER PORTAL STATE & ACTIONS (Steps 3–9)
  // =========================================================================

  // Dashboard Summary
  final totalDoctors = 0.obs;
  final totalDepartments = 0.obs;
  final summaryTodaysTokens = 0.obs;
  final doctorsOnLeaveToday = 0.obs;
  final doctorWarnings = <Map<String, dynamic>>[].obs;
  final isPortalLoading = false.obs;

  // Global defaults set in Hospital Info (Step 1) and applied to new doctors
  final defaultWalkinTokens = 4.obs;
  final defaultAdvanceBookingDays = 3.obs;

  // Master Departments & Doctors
  final masterDepartments = <MasterDepartmentModel>[].obs;
  final doctors = <DoctorModel>[].obs;

  // Leaves & Holidays
  final doctorLeaves = <DoctorLeaveModel>[].obs;
  final hospitalHolidays = <HospitalHolidayModel>[].obs;

  // Token Settings
  final tokenSettings = const TokenSettingsModel().obs;

  void _showFeedback(String title, String message, {bool isError = false}) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(14),
      backgroundColor: isError ? Colors.red.shade50 : Colors.green.shade50,
      colorText: isError ? Colors.red.shade900 : Colors.green.shade900,
    );
  }

  Future<void> loadDashboardSummary() async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.getDashboardSummary();
      if (res['success'] == true && res['summary'] is Map) {
        final s = Map<String, dynamic>.from(res['summary'] as Map);
        totalDoctors.value = _dashboardInt(s['total_doctors']);
        totalDepartments.value = _dashboardInt(s['total_departments']);
        summaryTodaysTokens.value = _dashboardInt(s['todays_tokens']);
        doctorsOnLeaveToday.value = _dashboardInt(s['doctors_on_leave_today']);
        final rawWarnings = s['warnings'];
        if (rawWarnings is List) {
          doctorWarnings.assignAll(
            rawWarnings.whereType<Map>().map(
              (w) => Map<String, dynamic>.from(w),
            ),
          );
        } else {
          doctorWarnings.clear();
        }
      }
    } catch (_) {
      // Keep cached values when offline
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<bool> updateHospitalProfile(
    Map<String, dynamic> payload, {
    bool silent = false,
  }) async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.updateHospitalProfile(payload);
      if (res['success'] == true) {
        final raw = res['hospital'];
        if (raw is Map) {
          currentHospital.value = HospitalModel.fromMap(
            Map<String, dynamic>.from(raw),
          );
        }
        if (!silent) {
          _showFeedback('Saved', 'Hospital details updated successfully.');
        }
        return true;
      }
      _showFeedback(
        'Could not save',
        (res['message'] ?? 'Failed to update hospital profile.').toString(),
        isError: true,
      );
      return false;
    } catch (_) {
      _showFeedback(
        'No internet',
        'Please check your internet connection and try again.',
        isError: true,
      );
      return false;
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<bool> completeSetupWizard() async {
    return updateHospitalProfile({'setup_completed': true}, silent: true);
  }

  Future<void> loadMasterDepartments({String? search}) async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.getMasterDepartments(search: search);
      if (res['success'] == true && res['master_departments'] is List) {
        final list = (res['master_departments'] as List)
            .whereType<Map>()
            .map(
              (e) => MasterDepartmentModel.fromMap(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList();
        masterDepartments.assignAll(list);
      }
    } catch (_) {
      // Ignore offline errors
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<bool> addDepartmentsBulk(List<int> masterDepartmentIds) async {
    if (masterDepartmentIds.isEmpty) return false;
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.addDepartmentsBulk(masterDepartmentIds);
      if (res['success'] == true) {
        await loadDepartments();
        await loadMasterDepartments();
        _showFeedback(
          'Departments added',
          '${masterDepartmentIds.length} department(s) added to your hospital.',
        );
        return true;
      }
      _showFeedback(
        'Error',
        (res['message'] ?? 'Could not add departments.').toString(),
        isError: true,
      );
      return false;
    } catch (_) {
      _showFeedback(
        'No internet',
        'Check your connection and try again.',
        isError: true,
      );
      return false;
    } finally {
      isPortalLoading.value = false;
    }
  }

  /// Ensures a master department is linked to this hospital (silently adding it if needed)
  /// and returns its [DepartmentModel] for doctor assignment.
  Future<DepartmentModel?> ensureDepartmentForMaster(
    MasterDepartmentModel master,
  ) async {
    final existing = departments.firstWhereOrNull(
      (d) =>
          d.masterDepartmentId == '${master.id}' ||
          d.name.toLowerCase() == master.name.toLowerCase(),
    );
    if (existing != null) return existing;

    final res = await ManagerApi.addDepartmentsBulk([master.id]);
    if (res['success'] == true) {
      await loadDepartments();
      await loadMasterDepartments();
      return departments.firstWhereOrNull(
        (d) =>
            d.masterDepartmentId == '${master.id}' ||
            d.name.toLowerCase() == master.name.toLowerCase(),
      );
    }
    return null;
  }

  Future<bool> requestOtherDepartment({
    required String name,
    String? description,
  }) async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.requestOtherDepartment(
        name: name.trim(),
        description: description?.trim(),
      );
      if (res['success'] == true) {
        await loadDepartments();
        await loadMasterDepartments();
        _showFeedback(
          'Sent for approval',
          '"${name.trim()}" was submitted to Admin for approval.',
        );
        return true;
      }
      _showFeedback(
        'Request failed',
        (res['message'] ?? 'Could not submit department request.').toString(),
        isError: true,
      );
      return false;
    } catch (_) {
      _showFeedback(
        'No internet',
        'Check your connection and try again.',
        isError: true,
      );
      return false;
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<bool> deleteDepartment(String departmentId) async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.deleteDepartment(departmentId);
      if (res['success'] == true) {
        departments.removeWhere((d) => d.departmentId == departmentId);
        await loadMasterDepartments();
        _showFeedback('Deleted', 'Department removed successfully.');
        return true;
      }
      _showFeedback(
        'Cannot delete',
        (res['message'] ?? 'Department could not be deleted.').toString(),
        isError: true,
      );
      return false;
    } catch (_) {
      _showFeedback(
        'No internet',
        'Check your connection and try again.',
        isError: true,
      );
      return false;
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<void> loadDoctors({int? departmentId, String? search}) async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.getDoctors(
        departmentId: departmentId,
        search: search,
      );
      if (res['success'] == true && res['doctors'] is List) {
        final list = (res['doctors'] as List)
            .whereType<Map>()
            .map((e) => DoctorModel.fromMap(Map<String, dynamic>.from(e)))
            .toList();
        doctors.assignAll(list);
      }
    } catch (_) {
      // Keep existing doctors list
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<DoctorModel?> createDoctor(Map<String, dynamic> payload) async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.createDoctor(payload);
      if (res['success'] == true && res['doctor'] is Map) {
        final created = DoctorModel.fromMap(
          Map<String, dynamic>.from(res['doctor'] as Map),
        );
        doctors.insert(0, created);
        _showFeedback('Doctor added', 'Dr. ${created.name} added.');
        return created;
      }
      _showFeedback(
        'Error',
        (res['message'] ?? 'Could not save doctor.').toString(),
        isError: true,
      );
      return null;
    } catch (_) {
      _showFeedback(
        'No internet',
        'Check your connection and try again.',
        isError: true,
      );
      return null;
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<DoctorModel?> updateDoctor(
    int doctorId,
    Map<String, dynamic> payload,
  ) async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.updateDoctor(doctorId, payload);
      if (res['success'] == true && res['doctor'] is Map) {
        final updated = DoctorModel.fromMap(
          Map<String, dynamic>.from(res['doctor'] as Map),
        );
        final idx = doctors.indexWhere((d) => d.id == doctorId);
        if (idx != -1) doctors[idx] = updated;
        _showFeedback('Updated', 'Dr. ${updated.name} updated.');
        return updated;
      }
      _showFeedback(
        'Error',
        (res['message'] ?? 'Could not update doctor.').toString(),
        isError: true,
      );
      return null;
    } catch (_) {
      _showFeedback(
        'No internet',
        'Check your connection and try again.',
        isError: true,
      );
      return null;
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<bool> toggleDoctorLeave(DoctorModel doctor) async {
    final target = doctor.isOnLeave ? 'available' : 'on_leave';
    try {
      final res = await ManagerApi.toggleDoctorStatus(
        doctor.id,
        leaveStatus: target,
      );
      if (res['success'] == true) {
        await loadDoctors();
        _showFeedback(
          'Status updated',
          'Dr. ${doctor.name} is now ${target == 'available' ? 'Available' : 'On Leave'}.',
        );
        return true;
      }
      _showFeedback(
        'Error',
        (res['message'] ?? 'Could not update doctor status.').toString(),
        isError: true,
      );
      return false;
    } catch (_) {
      _showFeedback(
        'No internet',
        'Check your connection and try again.',
        isError: true,
      );
      return false;
    }
  }

  Future<bool> deleteDoctor(int doctorId) async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.deleteDoctor(doctorId);
      if (res['success'] == true) {
        doctors.removeWhere((d) => d.id == doctorId);
        _showFeedback('Deleted', 'Doctor removed.');
        return true;
      }
      _showFeedback(
        'Cannot delete',
        (res['message'] ?? 'Could not delete doctor.').toString(),
        isError: true,
      );
      return false;
    } catch (_) {
      _showFeedback(
        'No internet',
        'Check your connection and try again.',
        isError: true,
      );
      return false;
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<List<DoctorScheduleModel>> loadDoctorSchedules(int doctorId) async {
    try {
      final res = await ManagerApi.getDoctorSchedules(doctorId);
      if (res['success'] == true && res['schedules'] is List) {
        return (res['schedules'] as List)
            .whereType<Map>()
            .map(
              (e) => DoctorScheduleModel.fromMap(Map<String, dynamic>.from(e)),
            )
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<bool> saveDoctorSchedules(
    int doctorId,
    List<Map<String, dynamic>> shifts,
  ) async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.saveDoctorSchedules(doctorId, shifts);
      if (res['success'] == true) {
        await loadDoctors();
        await loadDashboardSummary();
        _showFeedback('Schedule saved', 'Doctor schedule updated successfully.');
        return true;
      }
      _showFeedback(
        'Error',
        (res['message'] ?? 'Could not save schedule.').toString(),
        isError: true,
      );
      return false;
    } catch (_) {
      _showFeedback(
        'No internet',
        'Check your connection and try again.',
        isError: true,
      );
      return false;
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<void> loadLeavesAndHolidays() async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.getLeavesAndHolidays();
      if (res['success'] == true) {
        if (res['doctor_leaves'] is List) {
          doctorLeaves.assignAll(
            (res['doctor_leaves'] as List)
                .whereType<Map>()
                .map(
                  (e) =>
                      DoctorLeaveModel.fromMap(Map<String, dynamic>.from(e)),
                )
                .toList(),
          );
        }
        if (res['holidays'] is List) {
          hospitalHolidays.assignAll(
            (res['holidays'] as List)
                .whereType<Map>()
                .map(
                  (e) =>
                      HospitalHolidayModel.fromMap(Map<String, dynamic>.from(e)),
                )
                .toList(),
          );
        }
      }
    } catch (_) {
      // Keep local list
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<bool> saveDoctorLeaves({
    required int doctorId,
    required List<String> dates,
    String? reason,
  }) async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.saveDoctorLeaves(
        doctorId: doctorId,
        dates: dates,
        reason: reason,
      );
      if (res['success'] == true) {
        await loadLeavesAndHolidays();
        _showFeedback('Leaves saved', 'Doctor leave dates updated.');
        return true;
      }
      _showFeedback(
        'Error',
        (res['message'] ?? 'Could not save leaves.').toString(),
        isError: true,
      );
      return false;
    } catch (_) {
      _showFeedback(
        'No internet',
        'Check your connection and try again.',
        isError: true,
      );
      return false;
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<bool> deleteDoctorLeave(int id) async {
    try {
      final res = await ManagerApi.deleteDoctorLeave(id);
      if (res['success'] == true) {
        doctorLeaves.removeWhere((l) => l.id == id);
        _showFeedback('Removed', 'Leave date removed.');
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> addHospitalHolidays({
    required List<String> dates,
    String? title,
  }) async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.addHospitalHolidays(
        dates: dates,
        title: title,
      );
      if (res['success'] == true) {
        await loadLeavesAndHolidays();
        _showFeedback('Holidays saved', 'Hospital holiday dates saved.');
        return true;
      }
      _showFeedback(
        'Error',
        (res['message'] ?? 'Could not save holidays.').toString(),
        isError: true,
      );
      return false;
    } catch (_) {
      _showFeedback(
        'No internet',
        'Check your connection and try again.',
        isError: true,
      );
      return false;
    } finally {
      isPortalLoading.value = false;
    }
  }

  Future<bool> deleteHospitalHoliday(int id) async {
    try {
      final res = await ManagerApi.deleteHospitalHoliday(id);
      if (res['success'] == true) {
        hospitalHolidays.removeWhere((h) => h.id == id);
        _showFeedback('Removed', 'Holiday removed.');
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> loadTokenSettings() async {
    try {
      final res = await ManagerApi.getTokenSettings();
      if (res['success'] == true && res['settings'] is Map) {
        tokenSettings.value = TokenSettingsModel.fromMap(
          Map<String, dynamic>.from(res['settings'] as Map),
        );
      }
    } catch (_) {}
  }

  Future<bool> updateTokenSettings(Map<String, dynamic> payload) async {
    isPortalLoading.value = true;
    try {
      final res = await ManagerApi.updateTokenSettings(payload);
      if (res['success'] == true && res['settings'] is Map) {
        tokenSettings.value = TokenSettingsModel.fromMap(
          Map<String, dynamic>.from(res['settings'] as Map),
        );
        _showFeedback('Saved', 'Settings updated successfully.');
        return true;
      }
      _showFeedback(
        'Error',
        (res['message'] ?? 'Could not update settings.').toString(),
        isError: true,
      );
      return false;
    } catch (_) {
      _showFeedback(
        'No internet',
        'Check your connection and try again.',
        isError: true,
      );
      return false;
    } finally {
      isPortalLoading.value = false;
    }
  }
}
