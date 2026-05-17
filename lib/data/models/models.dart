// lib/data/models/employee_model.dart

class Employee {
  final String employeeId;
  final String name;
  final String email;
  final String department;
  final String phone;
  final int leaveRemaining;
  final String imageName;

  Employee({
    required this.employeeId,
    required this.name,
    required this.email,
    required this.department,
    required this.phone,
    required this.leaveRemaining,
    required this.imageName,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      employeeId: json['employee_id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      department: json['department'] ?? '',
      phone: json['phone'] ?? '',
      leaveRemaining: int.tryParse(json['leave_remaining'].toString()) ?? 0,
      imageName: json['image_name'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'employee_id': employeeId,
    'name': name,
    'email': email,
    'department': department,
    'phone': phone,
    'leave_remaining': leaveRemaining,
    'image_name': imageName,
  };

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}

// lib/data/models/attendance_model.dart
class AttendanceRecord {
  final String employeeId;
  final String date;
  final String time;
  final String status;

  AttendanceRecord({
    required this.employeeId,
    required this.date,
    required this.time,
    required this.status,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      employeeId: json['employee_id'] ?? '',
      date: json['date'] ?? '',
      time: json['time'] ?? '',
      status: json['status'] ?? '',
    );
  }

  factory AttendanceRecord.fromCsvRow(List<dynamic> row) {
    return AttendanceRecord(
      employeeId: row[0].toString(),
      date: row[1].toString(),
      time: row[2].toString(),
      status: row[3].toString(),
    );
  }
}

// lib/data/models/leave_model.dart
class LeaveRequest {
  final String requestId;
  final String employeeId;
  final String fromDate;
  final String toDate;
  final String reason;
  final String status;

  LeaveRequest({
    required this.requestId,
    required this.employeeId,
    required this.fromDate,
    required this.toDate,
    required this.reason,
    required this.status,
  });

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    return LeaveRequest(
      requestId: json['request_id'] ?? '',
      employeeId: json['employee_id'] ?? '',
      fromDate: json['from_date'] ?? '',
      toDate: json['to_date'] ?? '',
      reason: json['reason'] ?? '',
      status: json['status'] ?? 'pending',
    );
  }

  bool get isPending => status.toLowerCase() == 'pending';
  bool get isApproved => status.toLowerCase() == 'approved';
  bool get isRejected => status.toLowerCase() == 'rejected';
}

// lib/data/models/face_recognition_result.dart
class FaceRecognitionResult {
  final bool matched;
  final String? employeeId;
  final bool? attendanceMarked;
  final String? message;

  FaceRecognitionResult({
    required this.matched,
    this.employeeId,
    this.attendanceMarked,
    this.message,
  });

  factory FaceRecognitionResult.fromJson(Map<String, dynamic> json) {
    return FaceRecognitionResult(
      matched: json['matched'] ?? false,
      employeeId: json['employee_id'],
      attendanceMarked: json['attendance_marked'],
      message: json['message'],
    );
  }
}
