// lib/core/constants/app_constants.dart

class AppConstants {
  // Base URL - change to your backend IP/domain
  static const String baseUrl = 'http://127.0.0.1:8000';

  // API Endpoints
  static const String employeesEndpoint = '/employee/';
  static const String addEmployeeEndpoint = '/employee/add';
  static const String recognizeFaceEndpoint = '/face/recognize';
  static const String attendanceEndpoint = '/attendance/';
  static const String leaveRequestEndpoint = '/leave/request';
  static const String allLeaveEndpoint = '/leave/';
  static const String pendingLeaveEndpoint = '/leave/pending';

  // Admin credentials
  static const String adminEmail = 'admin@company.com';
  static const String adminPassword = 'admin123';

  // Employee default password suffix
  static const String employeePasswordSuffix = '@emp123';

  // App info
  static const String appName = 'AttendX';
  static const String appVersion = '1.0.0';

  // Storage keys
  static const String userTypeKey = 'user_type';
  static const String employeeIdKey = 'employee_id';
  static const String employeeNameKey = 'employee_name';
  static const String isLoggedInKey = 'is_logged_in';
}

class UserType {
  static const String admin = 'admin';
  static const String employee = 'employee';
}
