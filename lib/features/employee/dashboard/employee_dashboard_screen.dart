// lib/features/employee/dashboard/employee_dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import '../../../data/services/auth_service.dart';

class EmployeeDashboardScreen extends StatefulWidget {
  const EmployeeDashboardScreen({super.key});

  @override
  State<EmployeeDashboardScreen> createState() =>
      _EmployeeDashboardScreenState();
}

class _EmployeeDashboardScreenState extends State<EmployeeDashboardScreen> {
  final _api = ApiService();
  bool _loading = true;
  String? _error;

  // Live data from API
  Employee? _freshEmployee;       // refreshed from backend (has up-to-date leaveRemaining)
  List<LeaveRequest> _myLeaves = [];
  List<AttendanceRecord> _myAttendance = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final emp = context.read<AuthProvider>().currentEmployee;
    if (emp == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // Fetch all three in parallel
      final results = await Future.wait([
        _api.getEmployeeLeaveRequests(emp.employeeId),
        _api.getAttendance(),
        _api.getEmployees(),                   // to get fresh leaveRemaining
      ]);

      final leaves = results[0] as List<LeaveRequest>;
      final allAttendance = results[1] as List<AttendanceRecord>;
      final allEmployees = results[2] as List<Employee>;

      // Get the freshest version of this employee from the API
      Employee? fresh;
      try {
        fresh = allEmployees.firstWhere((e) => e.employeeId == emp.employeeId);
      } catch (_) {
        fresh = emp; // fall back to session copy
      }

      // Filter attendance to only this employee's records
      final myRecords = allAttendance
          .where((a) => a.employeeId == emp.employeeId)
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      if (mounted) {
        setState(() {
          _freshEmployee = fresh;
          _myLeaves = leaves;
          _myAttendance = myRecords;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Could not load data. Check backend connection.';
          _loading = false;
        });
      }
    }
  }

  // ─── Computed Properties ───────────────────────────────────────────────────

  String get _todayStr => DateFormat('yyyy-MM-dd').format(DateTime.now());

  bool get _markedToday =>
      _myAttendance.any((a) => a.date == _todayStr);

  String? get _todayCheckInTime {
    try {
      return _myAttendance.firstWhere((a) => a.date == _todayStr).time;
    } catch (_) {
      return null;
    }
  }

  /// Present days in the current calendar month
  int get _presentThisMonth {
    final monthStr = DateFormat('yyyy-MM').format(DateTime.now());
    return _myAttendance.where((a) => a.date.startsWith(monthStr)).length;
  }

  /// Working days so far this month (Mon–Fri, up to today)
  int get _workingDaysThisMonth {
    final now = DateTime.now();
    int count = 0;
    for (int d = 1; d <= now.day; d++) {
      final dt = DateTime(now.year, now.month, d);
      if (dt.weekday != DateTime.saturday && dt.weekday != DateTime.sunday) {
        count++;
      }
    }
    return count;
  }

  int get _absentThisMonth =>
      (_workingDaysThisMonth - _presentThisMonth).clamp(0, _workingDaysThisMonth);

  double get _attendancePct => _workingDaysThisMonth == 0
      ? 0
      : (_presentThisMonth / _workingDaysThisMonth * 100).clamp(0, 100);

  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Use fresh employee if loaded, otherwise fall back to session copy
    final emp = _freshEmployee ?? context.watch<AuthProvider>().currentEmployee;
    if (emp == null) return const SizedBox.shrink();

    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.info));
    }

    if (_error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off_outlined,
              size: 48, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text(_error!,
              style: GoogleFonts.spaceGrotesk(
                  color: AppColors.textSecondary, fontSize: 13),
              textAlign: TextAlign.center),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh, size: 16),
            label: Text('Retry', style: GoogleFonts.spaceGrotesk()),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.info),
          ),
        ]),
      );
    }

    return RefreshIndicator(
      color: AppColors.info,
      backgroundColor: AppColors.surface,
      onRefresh: _loadData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _buildGreeting(emp),
          const SizedBox(height: 24),
          _buildTodayStatus(),
          const SizedBox(height: 20),
          _buildMonthSummary(emp),
          const SizedBox(height: 20),
          _buildQuickStats(emp),
          const SizedBox(height: 24),
          _buildProfileCard(emp),
          const SizedBox(height: 24),
          _buildRecentLeaves(),
          const SizedBox(height: 24),
          _buildRecentAttendance(),
        ]),
      ),
    );
  }

  Widget _buildGreeting(Employee emp) {
    final h = DateTime.now().hour;
    final greeting =
        h < 12 ? 'Good morning' : h < 17 ? 'Good afternoon' : 'Good evening';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$greeting, 👋',
          style: GoogleFonts.spaceGrotesk(
              fontSize: 14, color: AppColors.textSecondary)),
      const SizedBox(height: 4),
      Text(emp.name.split(' ').first,
          style: GoogleFonts.syne(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: -0.5)),
      Text(DateFormat('EEEE, d MMMM').format(DateTime.now()),
          style: GoogleFonts.spaceGrotesk(
              fontSize: 13, color: AppColors.textSecondary)),
    ]);
  }

  Widget _buildTodayStatus() {
    final marked = _markedToday;
    final time = _todayCheckInTime;

    return GlassCard(
      borderColor: marked
          ? AppColors.success.withOpacity(0.4)
          : AppColors.warning.withOpacity(0.3),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: (marked ? AppColors.success : AppColors.warning)
                .withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            marked ? Icons.check_circle_outline : Icons.schedule_outlined,
            color: marked ? AppColors.success : AppColors.warning,
            size: 28,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              marked ? 'Attendance Marked ✅' : 'Not Yet Marked',
              style: GoogleFonts.syne(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary),
            ),
            Text(
              marked
                  ? 'Checked in at $time'
                  : 'Tap Mark Attendance to check in',
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 12, color: AppColors.textSecondary),
            ),
          ]),
        ),
        StatusBadge(status: marked ? 'Present' : 'pending'),
      ]),
    );
  }

  /// Live month attendance summary bar
  Widget _buildMonthSummary(Employee emp) {
    final pct = _attendancePct;
    final color = pct >= 75 ? AppColors.success : AppColors.warning;

    return GlassCard(
      borderColor: color.withOpacity(0.25),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(DateFormat('MMMM yyyy').format(DateTime.now()),
              style: GoogleFonts.syne(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const Spacer(),
          Text('${pct.toStringAsFixed(0)}% attendance',
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct / 100,
            minHeight: 8,
            backgroundColor: AppColors.surfaceLight,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          _MonthChip('Present', _presentThisMonth, AppColors.success),
          const SizedBox(width: 10),
          _MonthChip('Absent', _absentThisMonth, AppColors.error),
          const SizedBox(width: 10),
          _MonthChip('Working Days', _workingDaysThisMonth, AppColors.info),
        ]),
      ]),
    );
  }

  Widget _buildQuickStats(Employee emp) {
    final approved = _myLeaves.where((l) => l.isApproved).length;
    final pending = _myLeaves.where((l) => l.isPending).length;

    return GridView.count(
      crossAxisCount: 3,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.0,
      children: [
        // Live leave remaining from fresh API data
        _MiniStat(
          value: '${emp.leaveRemaining}',
          label: 'Leave Left',
          color: AppColors.info,
          icon: Icons.beach_access_outlined,
        ),
        _MiniStat(
          value: '$approved',
          label: 'Approved',
          color: AppColors.success,
          icon: Icons.check_circle_outline,
        ),
        _MiniStat(
          value: '$pending',
          label: 'Pending',
          color: AppColors.warning,
          icon: Icons.pending_outlined,
        ),
      ],
    );
  }

  Widget _buildProfileCard(Employee emp) {
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          EmployeeAvatar(initials: emp.initials, size: 52, color: AppColors.info),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(emp.name,
                  style: GoogleFonts.syne(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              Text(emp.employeeId,
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 12, color: AppColors.info)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.info.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(emp.department,
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.info)),
          ),
        ]),
        const SizedBox(height: 16),
        const Divider(color: Color(0xFF1A2E4A)),
        const SizedBox(height: 12),
        Row(children: [
          _ProfileDetail(icon: Icons.email_outlined, text: emp.email),
          const SizedBox(width: 16),
          _ProfileDetail(icon: Icons.phone_outlined, text: emp.phone),
        ]),
      ]),
    );
  }

  Widget _buildRecentLeaves() {
    final recent = _myLeaves.take(3).toList();

    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionHeader(
          title: 'Recent Leave Requests',
          subtitle: '${_myLeaves.length} total',
        ),
        const SizedBox(height: 16),
        if (recent.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('No leave requests yet',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 13, color: AppColors.textMuted)),
            ),
          )
        else
          ...recent.map((l) {
            int days = 1;
            try {
              final from = DateTime.parse(l.fromDate);
              final to = DateTime.parse(l.toDate);
              days = to.difference(from).inDays + 1;
            } catch (_) {}
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${l.fromDate}  →  ${l.toDate}',
                            style: GoogleFonts.spaceGrotesk(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                        Text(
                          '$days day${days > 1 ? 's' : ''}  ·  ${l.reason}',
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 11, color: AppColors.textSecondary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ]),
                ),
                const SizedBox(width: 8),
                StatusBadge(status: l.status),
              ]),
            );
          }),
      ]),
    );
  }

  Widget _buildRecentAttendance() {
    final recent = _myAttendance.take(5).toList();
    if (recent.isEmpty) return const SizedBox.shrink();

    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionHeader(
          title: 'Recent Attendance',
          subtitle: 'Last 5 records',
        ),
        const SizedBox(height: 16),
        ...recent.map((a) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                Container(
                  width: 40,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(children: [
                    Text(
                      _dayAbbr(a.date),
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted),
                    ),
                    Text(
                      _dayNum(a.date),
                      style: GoogleFonts.syne(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success),
                    ),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.date,
                            style: GoogleFonts.spaceGrotesk(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                        Text('Checked in at ${a.time}',
                            style: GoogleFonts.spaceGrotesk(
                                fontSize: 11, color: AppColors.textSecondary)),
                      ]),
                ),
                StatusBadge(status: a.status),
              ]),
            )),
      ]),
    );
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  String _dayAbbr(String dateStr) {
    try {
      return DateFormat('EEE').format(DateTime.parse(dateStr)).toUpperCase();
    } catch (_) {
      return '';
    }
  }

  String _dayNum(String dateStr) {
    try {
      return DateFormat('d').format(DateTime.parse(dateStr));
    } catch (_) {
      return '';
    }
  }
}

// ─── Small Widgets ─────────────────────────────────────────────────────────────

class _MonthChip extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _MonthChip(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(children: [
          Text('$value',
              style: GoogleFonts.syne(
                  fontSize: 18, fontWeight: FontWeight.w700, color: color)),
          Text(label,
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 9, color: AppColors.textSecondary),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  final IconData icon;

  const _MiniStat({
    required this.value,
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderColor: color.withOpacity(0.25),
      padding: const EdgeInsets.all(14),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 8),
        Text(value,
            style: GoogleFonts.syne(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
        Text(label,
            style: GoogleFonts.spaceGrotesk(
                fontSize: 10, color: AppColors.textSecondary),
            textAlign: TextAlign.center),
      ]),
    );
  }
}

class _ProfileDetail extends StatelessWidget {
  final IconData icon;
  final String text;
  const _ProfileDetail({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(children: [
        Icon(icon, size: 14, color: AppColors.textMuted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 11, color: AppColors.textSecondary),
              overflow: TextOverflow.ellipsis),
        ),
      ]),
    );
  }
}