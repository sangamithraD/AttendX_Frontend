// lib/features/admin/admin_shell.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../data/services/auth_service.dart';
import '../auth/login_screen.dart';
import 'dashboard/admin_dashboard_screen.dart';
import 'employees/employees_screen.dart';
import 'employees/add_employee_screen.dart';
import 'leave/leave_requests_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _currentIndex = 0;
  bool _sidebarExpanded = true;

  final List<_NavItem> _navItems = [
    _NavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard,
        label: 'Dashboard'),
    _NavItem(icon: Icons.people_outline, activeIcon: Icons.people,
        label: 'Employees'),
    _NavItem(icon: Icons.person_add_outlined, activeIcon: Icons.person_add,
        label: 'Add Employee'),
    _NavItem(icon: Icons.event_note_outlined, activeIcon: Icons.event_note,
        label: 'Leave Requests'),
  ];

  final List<Widget> _screens = [
    const AdminDashboardScreen(),
    const EmployeesScreen(),
    const AddEmployeeScreen(),
    const LeaveRequestsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 720;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: isWide ? _buildWideLayout() : _buildNarrowLayout(),
    );
  }

  Widget _buildWideLayout() {
    return Row(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: _sidebarExpanded ? 240 : 72,
          child: _buildSidebar(expanded: _sidebarExpanded),
        ),
        Expanded(
          child: Column(
            children: [
              _buildTopBar(),
              Expanded(child: _screens[_currentIndex]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNarrowLayout() {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildMobileAppBar(),
      drawer: SizedBox(width: 240, child: _buildSidebar(expanded: true)),
      body: _screens[_currentIndex],
    );
  }

  PreferredSizeWidget _buildMobileAppBar() {
    return AppBar(
      backgroundColor: AppColors.sidebar,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu, color: AppColors.textSecondary),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: Text(_navItems[_currentIndex].label,
          style: GoogleFonts.syne(fontSize: 17, fontWeight: FontWeight.w700,
              color: AppColors.textPrimary)),
    );
  }

  Widget _buildTopBar() {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.sidebar,
        border: Border(bottom: BorderSide(color: Color(0xFF1A2E4A))),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              _sidebarExpanded
                  ? Icons.chevron_left
                  : Icons.chevron_right,
              color: AppColors.textSecondary,
            ),
            onPressed: () =>
                setState(() => _sidebarExpanded = !_sidebarExpanded),
          ),
          const SizedBox(width: 8),
          Text(
            _navItems[_currentIndex].label,
            style: GoogleFonts.syne(
                fontSize: 17, fontWeight: FontWeight.w700,
                color: AppColors.textPrimary),
          ),
          const Spacer(),
          _TopBarNotification(),
          const SizedBox(width: 12),
          _TopBarProfile(),
        ],
      ),
    );
  }

  Widget _buildSidebar({required bool expanded}) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.sidebar,
        border: Border(right: BorderSide(color: Color(0xFF1A2E4A))),
      ),
      child: Column(
        children: [
          // Logo area
          Container(
            height: 64,
            padding: EdgeInsets.symmetric(
                horizontal: expanded ? 20 : 12, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.accent.withOpacity(0.4)),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.fingerprint,
                      color: AppColors.accent, size: 20),
                ),
                if (expanded) ...[
                  const SizedBox(width: 12),
                  Text(
                    AppConstants.appName,
                    style: GoogleFonts.syne(
                        fontSize: 20, fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary, letterSpacing: -0.5),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFF1A2E4A)),
          const SizedBox(height: 12),
          if (expanded)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text('MAIN MENU',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 10, fontWeight: FontWeight.w700,
                      color: AppColors.textMuted, letterSpacing: 1.5)),
            ),
          const SizedBox(height: 8),
          // Nav items
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 8),
              itemCount: _navItems.length,
              itemBuilder: (_, i) => _buildNavItem(i, expanded),
            ),
          ),
          const Divider(height: 1, color: Color(0xFF1A2E4A)),
          _buildLogoutTile(expanded),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, bool expanded) {
    final item = _navItems[index];
    final selected = _currentIndex == index;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: selected ? AppColors.accent.withOpacity(0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: selected
            ? Border.all(color: AppColors.accent.withOpacity(0.25))
            : null,
      ),
      child: ListTile(
        dense: true,
        contentPadding: EdgeInsets.symmetric(
            horizontal: expanded ? 12 : 8, vertical: 2),
        leading: Icon(
          selected ? item.activeIcon : item.icon,
          color: selected ? AppColors.accent : AppColors.textSecondary,
          size: 20,
        ),
        title: expanded
            ? Text(
                item.label,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? AppColors.accent : AppColors.textSecondary,
                ),
              )
            : null,
        onTap: () => setState(() => _currentIndex = index),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildLogoutTile(bool expanded) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 8, vertical: 8),
      child: ListTile(
        dense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 8),
        leading: const Icon(Icons.logout, color: AppColors.error, size: 20),
        title: expanded
            ? Text('Sign Out',
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 13, color: AppColors.error))
            : null,
        onTap: () async {
          await context.read<AuthProvider>().logout();
          if (mounted) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            );
          }
        },
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

// ─── Top Bar Widgets ──────────────────────────────────────────────────────────

class _TopBarNotification extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined,
              color: AppColors.textSecondary, size: 22),
          onPressed: () {},
        ),
        Positioned(
          right: 8, top: 8,
          child: Container(
            width: 8, height: 8,
            decoration: const BoxDecoration(
              color: AppColors.error,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}

class _TopBarProfile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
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
            color: AppColors.accent.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.person, color: AppColors.accent, size: 16),
        ),
        const SizedBox(width: 8),
        Text('Admin',
            style: GoogleFonts.spaceGrotesk(
                fontSize: 13, fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
      ]),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  _NavItem({required this.icon, required this.activeIcon, required this.label});
}