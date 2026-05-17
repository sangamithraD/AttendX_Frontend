// lib/data/services/auth_service.dart

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../../core/constants/app_constants.dart';

class AuthProvider extends ChangeNotifier {
  String? _userType;
  Employee? _currentEmployee;
  bool _isLoading = false;
  String? _error;

  String? get userType => _userType;
  Employee? get currentEmployee => _currentEmployee;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _userType != null;
  bool get isAdmin => _userType == UserType.admin;

  final ApiService _api = ApiService();

  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool(AppConstants.isLoggedInKey) ?? false;
    if (isLoggedIn) {
      _userType = prefs.getString(AppConstants.userTypeKey);
      final empId = prefs.getString(AppConstants.employeeIdKey);
      if (_userType == UserType.employee && empId != null) {
        try {
          final employees = await _api.getEmployees();
          _currentEmployee = employees.firstWhere(
            (e) => e.employeeId == empId,
            orElse: () => throw Exception('Employee not found'),
          );
        } catch (_) {
          await logout();
          return;
        }
      }
      notifyListeners();
    }
  }

  Future<bool> loginAdmin(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 600));

    if (email == AppConstants.adminEmail && password == AppConstants.adminPassword) {
      _userType = UserType.admin;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.isLoggedInKey, true);
      await prefs.setString(AppConstants.userTypeKey, UserType.admin);
      _isLoading = false;
      notifyListeners();
      return true;
    }
    _error = 'Invalid admin credentials';
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> loginEmployee(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final employee = await _api.loginEmployee(email, password);
      if (employee != null) {
        _currentEmployee = employee;
        _userType = UserType.employee;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(AppConstants.isLoggedInKey, true);
        await prefs.setString(AppConstants.userTypeKey, UserType.employee);
        await prefs.setString(AppConstants.employeeIdKey, employee.employeeId);
        await prefs.setString(AppConstants.employeeNameKey, employee.name);
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _error = 'Invalid employee credentials';
    } catch (e) {
      _error = 'Connection error. Check backend server.';
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    _userType = null;
    _currentEmployee = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    notifyListeners();
  }
}
