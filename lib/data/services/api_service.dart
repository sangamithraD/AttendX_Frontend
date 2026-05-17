// lib/data/services/api_service.dart

import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../models/models.dart';
import '../../core/constants/app_constants.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final String _base = AppConstants.baseUrl;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // ─── Employees ────────────────────────────────────────────────────────────

  Future<List<Employee>> getEmployees({String search = ''}) async {
    final uri = Uri.parse('$_base${AppConstants.employeesEndpoint}')
        .replace(queryParameters: search.isNotEmpty ? {'search': search} : {});
    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => Employee.fromJson(e)).toList();
    }
    throw Exception('Failed to fetch employees: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> addEmployee({
    required String employeeId,
    required String name,
    required String email,
    required String department,
    required String phone,
    required int leaveRemaining,
    required Uint8List imageBytes,
    required String fileName,
  }) async {
    final uri = Uri.parse('$_base${AppConstants.addEmployeeEndpoint}');
    final request = http.MultipartRequest('POST', uri);
    request.fields['employee_id'] = employeeId;
    request.fields['name'] = name;
    request.fields['email'] = email;
    request.fields['department'] = department;
    request.fields['phone'] = phone;
    request.fields['leave_remaining'] = leaveRemaining.toString();
    request.files.add(http.MultipartFile.fromBytes(
      'file',
      imageBytes,
      filename: fileName,
      contentType: MediaType('image', 'jpeg'),
    ));
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    return jsonDecode(response.body);
  }

  // ─── Face Recognition ─────────────────────────────────────────────────────

  Future<FaceRecognitionResult> recognizeFace({
    required Uint8List imageBytes,
    required String fileName,
  }) async {
    final uri = Uri.parse('$_base${AppConstants.recognizeFaceEndpoint}');
    final request = http.MultipartRequest('POST', uri);
    request.files.add(http.MultipartFile.fromBytes(
      'file',
      imageBytes,
      filename: fileName,
      contentType: MediaType('image', 'jpeg'),
    ));
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final data = jsonDecode(response.body);
    return FaceRecognitionResult.fromJson(data);
  }

  // ─── Attendance ───────────────────────────────────────────────────────────

  Future<List<AttendanceRecord>> getAttendance() async {
    final uri = Uri.parse('$_base${AppConstants.attendanceEndpoint}');
    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => AttendanceRecord.fromJson(e)).toList();
    }
    throw Exception('Failed to fetch attendance');
  }

  // ─── Leave ────────────────────────────────────────────────────────────────

  Future<List<LeaveRequest>> getAllLeaveRequests() async {
    final uri = Uri.parse('$_base${AppConstants.allLeaveEndpoint}');
    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => LeaveRequest.fromJson(e)).toList();
    }
    throw Exception('Failed to fetch leave requests');
  }

  Future<List<LeaveRequest>> getPendingLeaveRequests() async {
    final uri = Uri.parse('$_base${AppConstants.pendingLeaveEndpoint}');
    final response = await http.get(uri, headers: _headers);
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((e) => LeaveRequest.fromJson(e)).toList();
    }
    throw Exception('Failed to fetch pending requests');
  }

  Future<Map<String, dynamic>> submitLeaveRequest({
    required String employeeId,
    required String fromDate,
    required String toDate,
    required String reason,
  }) async {
    final uri = Uri.parse('$_base${AppConstants.leaveRequestEndpoint}');
    final response = await http.post(
      uri,
      headers: _headers,
      body: jsonEncode({
        'employee_id': employeeId,
        'from_date': fromDate,
        'to_date': toDate,
        'reason': reason,
      }),
    );
    return jsonDecode(response.body);
  }

  Future<Map<String, dynamic>> updateLeaveStatus({
    required String requestId,
    required String status,
  }) async {
    final uri = Uri.parse('$_base/leave/$requestId');
    final response = await http.put(
      uri,
      headers: _headers,
      body: jsonEncode({'status': status}),
    );
    return jsonDecode(response.body);
  }

  // ─── Auth Helper ──────────────────────────────────────────────────────────

  Future<Employee?> loginEmployee(String email, String password) async {
    final employees = await getEmployees();
    for (final emp in employees) {
      final expectedPassword =
          '${emp.employeeId}${AppConstants.employeePasswordSuffix}';
      if (emp.email == email && password == expectedPassword) {
        return emp;
      }
    }
    return null;
  }

  Future<List<LeaveRequest>> getEmployeeLeaveRequests(String employeeId) async {
    final all = await getAllLeaveRequests();
    return all.where((r) => r.employeeId == employeeId).toList();
  }
}