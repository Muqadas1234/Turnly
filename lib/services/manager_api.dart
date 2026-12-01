import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_endpoints.dart';
import 'api_service.dart';

/// Manager-side HTTP client: dashboard summary, hospital setup/profile,
/// master/hospital departments, doctors, schedules, leaves/holidays, settings, and live queue control.
class ManagerApi {
  static Future<Map<String, String>> _headers() async {
    final token = await ApiService.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> _decode(http.Response r) {
    try {
      final d = jsonDecode(r.body);
      if (d is Map<String, dynamic>) return d;
    } catch (_) {}
    return {
      'success': false,
      'message': 'Unexpected server response (${r.statusCode})',
    };
  }

  static Future<Map<String, dynamic>> _get(
    String path, {
    Map<String, String>? query,
  }) async {
    try {
      final uri = Uri.parse('${ApiEndpoints.baseUrl}$path')
          .replace(queryParameters: query);
      return _decode(await http.get(uri, headers: await _headers()));
    } catch (e) {
      return {'success': false, 'message': 'No internet or server error: $e'};
    }
  }

  static Future<Map<String, dynamic>> _post(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    try {
      final r = await http.post(
        Uri.parse('${ApiEndpoints.baseUrl}$path'),
        headers: await _headers(),
        body: jsonEncode(body ?? {}),
      );
      return _decode(r);
    } catch (e) {
      return {'success': false, 'message': 'No internet or server error: $e'};
    }
  }

  static Future<Map<String, dynamic>> _put(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    try {
      final r = await http.put(
        Uri.parse('${ApiEndpoints.baseUrl}$path'),
        headers: await _headers(),
        body: jsonEncode(body ?? {}),
      );
      return _decode(r);
    } catch (e) {
      return {'success': false, 'message': 'No internet or server error: $e'};
    }
  }

  static Future<Map<String, dynamic>> _patch(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    try {
      final r = await http.patch(
        Uri.parse('${ApiEndpoints.baseUrl}$path'),
        headers: await _headers(),
        body: jsonEncode(body ?? {}),
      );
      return _decode(r);
    } catch (e) {
      return {'success': false, 'message': 'No internet or server error: $e'};
    }
  }

  static Future<Map<String, dynamic>> _delete(String path) async {
    try {
      final r = await http.delete(
        Uri.parse('${ApiEndpoints.baseUrl}$path'),
        headers: await _headers(),
      );
      return _decode(r);
    } catch (e) {
      return {'success': false, 'message': 'No internet or server error: $e'};
    }
  }

  // ---- Dashboard & Hospital Profile / Setup Wizard ----
  static Future<Map<String, dynamic>> getDashboardSummary() =>
      _get('/manager/summary');

  static Future<Map<String, dynamic>> updateHospitalProfile(
    Map<String, dynamic> payload,
  ) =>
      _patch('/hospitals/my-hospital', payload);

  // ---- Departments (Master list + Hospital list) ----
  static Future<Map<String, dynamic>> getMasterDepartments({String? search}) =>
      _get(
        '/departments/master',
        query: (search != null && search.trim().isNotEmpty)
            ? {'search': search.trim()}
            : null,
      );

  static Future<Map<String, dynamic>> addDepartmentsBulk(
    List<int> masterDepartmentIds,
  ) =>
      _post('/departments/bulk', {
        'master_department_ids': masterDepartmentIds,
      });

  static Future<Map<String, dynamic>> requestOtherDepartment({
    required String name,
    String? description,
  }) =>
      _post('/departments/request-other', {
        'name': name,
        if (description != null && description.isNotEmpty)
          'description': description,
      });

  static Future<Map<String, dynamic>> toggleDepartment(String id) =>
      _patch('/departments/$id/toggle');

  static Future<Map<String, dynamic>> deleteDepartment(String id) =>
      _delete('/departments/$id');

  // ---- Doctors & Visual Schedules ----
  static Future<Map<String, dynamic>> getDoctors({
    int? departmentId,
    String? search,
  }) {
    final q = <String, String>{};
    if (departmentId != null) q['department_id'] = '$departmentId';
    if (search != null && search.trim().isNotEmpty) q['search'] = search.trim();
    return _get('/doctors', query: q.isEmpty ? null : q);
  }

  static Future<Map<String, dynamic>> createDoctor(
    Map<String, dynamic> payload,
  ) =>
      _post('/doctors', payload);

  static Future<Map<String, dynamic>> updateDoctor(
    int id,
    Map<String, dynamic> payload,
  ) =>
      _put('/doctors/$id', payload);

  static Future<Map<String, dynamic>> toggleDoctorStatus(
    int id, {
    String? leaveStatus,
  }) =>
      _patch(
        '/doctors/$id/toggle',
        leaveStatus == null ? null : {'leave_status': leaveStatus},
      );

  static Future<Map<String, dynamic>> deleteDoctor(int id) =>
      _delete('/doctors/$id');

  static Future<Map<String, dynamic>> getDoctorSchedules(int doctorId) =>
      _get('/doctors/$doctorId/schedules');

  static Future<Map<String, dynamic>> saveDoctorSchedules(
    int doctorId,
    List<Map<String, dynamic>> shifts,
  ) =>
      _put('/doctors/$doctorId/schedules', {'shifts': shifts});

  // ---- Leaves & Holidays ----
  static Future<Map<String, dynamic>> getLeavesAndHolidays() =>
      _get('/manager/leaves');

  static Future<Map<String, dynamic>> saveDoctorLeaves({
    required int doctorId,
    required List<String> dates,
    String? reason,
  }) =>
      _put('/manager/doctor-leaves', {
        'doctor_id': doctorId,
        'dates': dates,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      });

  static Future<Map<String, dynamic>> deleteDoctorLeave(int id) =>
      _delete('/manager/doctor-leaves/$id');

  static Future<Map<String, dynamic>> addHospitalHolidays({
    required List<String> dates,
    String? title,
  }) =>
      _post('/manager/holidays', {
        'dates': dates,
        if (title != null && title.isNotEmpty) 'title': title,
      });

  static Future<Map<String, dynamic>> deleteHospitalHoliday(int id) =>
      _delete('/manager/holidays/$id');

  // ---- Manager Token Settings ----
  static Future<Map<String, dynamic>> getTokenSettings() =>
      _get('/manager/settings');

  static Future<Map<String, dynamic>> updateTokenSettings(
    Map<String, dynamic> payload,
  ) =>
      _put('/manager/settings', payload);

  // ---- Live Queue Control (kept intact) ----
  static Future<Map<String, dynamic>> getQueueOverview(
    int doctorId, {
    String? date,
  }) =>
      _get('/queue/$doctorId', query: date == null ? null : {'date': date});

  static Future<Map<String, dynamic>> callNext(int doctorId, {String? date}) =>
      _post('/queue/$doctorId/call-next', date == null ? null : {'date': date});

  static Future<Map<String, dynamic>> completeCurrent(
    int doctorId, {
    String? date,
  }) =>
      _post(
        '/queue/$doctorId/complete-current',
        date == null ? null : {'date': date},
      );

  static Future<Map<String, dynamic>> completeToken(int tokenId) =>
      _post('/queue/tokens/$tokenId/complete');

  static Future<Map<String, dynamic>> skipToken(int tokenId) =>
      _post('/queue/tokens/$tokenId/skip');

  static Future<Map<String, dynamic>> recallToken(int tokenId) =>
      _post('/queue/tokens/$tokenId/recall');

  static Future<Map<String, dynamic>> cancelToken(int tokenId) =>
      _post('/queue/tokens/$tokenId/cancel');
}
