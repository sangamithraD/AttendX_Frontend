// lib/features/employee/employee_shell.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../data/services/auth_service.dart';
import '../auth/login_screen.dart';
import 'dashboard/employee_dashboard_screen.dart';
import 'attendance/mark_attendance_screen.dart';
import 'attendance/attendance_history_screen.dart';
import 'leave/request_leave_screen.dart';
import 'notifications/notifications_screen.dart';

class EmployeeShell extends StatefulWidget {
  const EmployeeShell({super.key});

  @override
  State<EmployeeShell> createState() => _EmployeeShellState();
}

class _EmployeeShellState extends State<EmployeeShell> {
  int _currentIndex = 0;

  final List<_NavItem> _navItems = [
    _NavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard,
        label: 'Home'),
    _NavItem(icon: Icons.camera_alt_outlined, activeIcon: Icons.camera_alt,
        label: 'Attendance'),
    _NavItem(icon: Icons.history_outlined, activeIcon: Icons.history,
        label: 'History'),
    _NavItem(icon: Icons.event_available_outlined,
        activeIcon: Icons.event_available, label: 'Leave'),
    _NavItem(icon: Icons.notifications_outlined,
        activeIcon: Icons.notifications, label: 'Alerts'),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 720;
    return isWide ? _buildWideLayout() : _buildNarrowLayout();
  }

  List<Widget> get _screens => [
    const EmployeeDashboardScreen(),
    const MarkAttendanceScreen(),
    const AttendanceHistoryScreen(),
    const RequestLeaveScreen(),
    const NotificationsScreen(),
  ];

  Widget _buildWideLayout() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(children: [
        SizedBox(width: 220, child: _buildSidebar()),
        Expanded(child: Column(children: [
          _buildTopBar(),
          Expanded(child: _screens[_currentIndex]),
        ])),
      ]),
    );
  }

  Widget _buildNarrowLayout() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _screens[_currentIndex],
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildTopBar() {
    final emp = context.watch<AuthProvider>().currentEmployee;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.sidebar,
        border: Border(bottom: BorderSide(color: Color(0xFF1A2E4A))),
      ),
      child: Row(children: [
        Text(_navItems[_currentIndex].label,
            style: GoogleFonts.syne(fontSize: 17, fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
        const Spacer(),
        if (emp != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF1A2E4A)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                  color: AppColors.info.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(emp.initials,
                    style: GoogleFonts.syne(fontSize: 11,
                        fontWeight: FontWeight.w700, color: AppColors.info)),
              ),
              const SizedBox(width: 8),
              Text(emp.name.split(' ').first,
                  style: GoogleFonts.spaceGrotesk(fontSize: 13,
                      fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            ]),
          ),
      ]),
    );
  }

  Widget _buildSidebar() {
    final emp = context.watch<AuthProvider>().currentEmployee;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.sidebar,
        border: Border(right: BorderSide(color: Color(0xFF1A2E4A))),
      ),
      child: Column(children: [
        // Header
        Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Row(children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: AppColors.info.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.info.withOpacity(0.4)),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.fingerprint, color: AppColors.info, size: 20),
            ),
            const SizedBox(width: 10),
            Text(AppConstants.appName,
                style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary, letterSpacing: -0.5)),
          ]),
        ),
        // Profile card
        if (emp != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.info.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.info.withOpacity(0.2)),
              ),
              child: Row(children: [
                Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.info.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(emp.initials,
                      style: GoogleFonts.syne(fontSize: 14,
                          fontWeight: FontWeight.w700, color: AppColors.info)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(emp.name,
                        style: GoogleFonts.spaceGrotesk(fontSize: 13,
                            fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        overflow: TextOverflow.ellipsis),
                    Text(emp.employeeId,
                        style: GoogleFonts.spaceGrotesk(fontSize: 11,
                            color: AppColors.textSecondary)),
                  ],
                )),
              ]),
            ),
          ),
        const SizedBox(height: 16),
        const Divider(height: 1, color: Color(0xFF1A2E4A)),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _navItems.length,
            itemBuilder: (_, i) {
              final item = _navItems[i];
              final selected = _currentIndex == i;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  color: selected ? AppColors.info.withOpacity(0.12) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: selected
                      ? Border.all(color: AppColors.info.withOpacity(0.25))
                      : null,
                ),
                child: ListTile(
                  dense: true,
                  leading: Icon(selected ? item.activeIcon : item.icon,
                      color: selected ? AppColors.info : AppColors.textSecondary,
                      size: 20),
                  title: Text(item.label,
                      style: GoogleFonts.spaceGrotesk(fontSize: 13,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                          color: selected ? AppColors.info : AppColors.textSecondary)),
                  onTap: () => setState(() => _currentIndex = i),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
          ),
        ),
        const Divider(height: 1, color: Color(0xFF1A2E4A)),
        Padding(
          padding: const EdgeInsets.all(12),
          child: ListTile(
            dense: true,
            leading: const Icon(Icons.logout, color: AppColors.error, size: 20),
            title: Text('Sign Out',
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 13, color: AppColors.error)),
            onTap: () async {
              await context.read<AuthProvider>().logout();
              if (mounted) {
                Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const LoginScreen()));
              }
            },
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.sidebar,
        border: Border(top: BorderSide(color: Color(0xFF1A2E4A))),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        backgroundColor: Colors.transparent,
        selectedItemColor: AppColors.info,
        unselectedItemColor: AppColors.textMuted,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: GoogleFonts.spaceGrotesk(
            fontSize: 10, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.spaceGrotesk(fontSize: 10),
        items: _navItems.map((item) => BottomNavigationBarItem(
          icon: Icon(item.icon, size: 22),
          activeIcon: Icon(item.activeIcon, size: 22),
          label: item.label,
        )).toList(),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  _NavItem({required this.icon, required this.activeIcon, required this.label});
}