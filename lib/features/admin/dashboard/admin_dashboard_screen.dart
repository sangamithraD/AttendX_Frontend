// lib/features/admin/dashboard/admin_dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import 'package:intl/intl.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _api = ApiService();
  bool _loading = true;
  String? _error;
  List<Employee> _employees = [];
  List<AttendanceRecord> _attendance = [];
  List<LeaveRequest> _leaves = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _api.getEmployees(),
        _api.getAttendance(),
        _api.getAllLeaveRequests(),
      ]);
      if (mounted) {
        setState(() {
          _employees = results[0] as List<Employee>;
          _attendance = results[1] as List<AttendanceRecord>;
          _leaves = results[2] as List<LeaveRequest>;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load data. Check your backend server.';
          _loading = false;
        });
      }
    }
  }

  // ─── Computed Properties ───────────────────────────────────────────────────

  String get _todayStr => DateFormat('yyyy-MM-dd').format(DateTime.now());

  /// Unique employee IDs present today
  Set<String> get _presentTodayIds =>
      _attendance.where((a) => a.date == _todayStr).map((a) => a.employeeId).toSet();

  int get _todayAttendanceCount => _presentTodayIds.length;

  int get _absentTodayCount =>
      (_employees.length - _todayAttendanceCount).clamp(0, _employees.length);

  int get _pendingLeaves =>
      _leaves.where((l) => l.status.toLowerCase() == 'pending').length;

  double get _attendancePct => _employees.isEmpty
      ? 0
      : (_todayAttendanceCount / _employees.length * 100).clamp(0, 100);

  Map<String, int> get _deptBreakdown {
    final map = <String, int>{};
    for (final e in _employees) {
      map[e.department] = (map[e.department] ?? 0) + 1;
    }
    return map;
  }

  List<String> get _last7Days => List.generate(7, (i) {
        final d = DateTime.now().subtract(Duration(days: 6 - i));
        return DateFormat('yyyy-MM-dd').format(d);
      });

  /// For each of last 7 days, count unique employees present
  List<double> get _last7DayCounts => _last7Days.map((d) {
        final ids = _attendance
            .where((a) => a.date == d)
            .map((a) => a.employeeId)
            .toSet();
        return ids.length.toDouble();
      }).toList();

  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.accent));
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
          ),
        ]),
      );
    }

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      onRefresh: _loadData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 28),
            _buildStatCards(),
            const SizedBox(height: 28),
            _buildAttendanceChart(),
            const SizedBox(height: 24),
            _buildMidRow(),
            const SizedBox(height: 24),
            _buildPendingLeaves(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            'Good ${_greeting()}, Admin 👋',
            style: GoogleFonts.syne(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat('EEEE, d MMMM yyyy').format(DateTime.now()),
            style: GoogleFonts.spaceGrotesk(
                fontSize: 13, color: AppColors.textSecondary),
          ),
        ]),
      ),
      GestureDetector(
        onTap: _loadData,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.circle, size: 8, color: AppColors.success),
            const SizedBox(width: 6),
            Text('Refresh',
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent)),
          ]),
        ),
      ),
    ]);
  }

  Widget _buildStatCards() {
    final pctStr = '${_attendancePct.toStringAsFixed(0)}%';
    final isWide = MediaQuery.of(context).size.width > 600;

    return GridView.count(
      crossAxisCount: isWide ? 4 : 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: isWide ? 1.4 : 1.3,
      children: [
        StatCard(
          title: 'Total Employees',
          value: _employees.length.toString(),
          icon: Icons.people_outline,
          color: AppColors.accent,
          subtitle: 'Registered',
        ),
        StatCard(
          title: 'Present Today',
          value: _todayAttendanceCount.toString(),
          icon: Icons.check_circle_outline,
          color: AppColors.success,
          // Shows real live percentage
          subtitle: _employees.isEmpty ? '—' : pctStr,
        ),
        StatCard(
          title: 'Absent Today',
          value: _absentTodayCount.toString(),
          icon: Icons.person_off_outlined,
          color: AppColors.error,
          subtitle: _employees.isEmpty
              ? '—'
              : '${(100 - _attendancePct).toStringAsFixed(0)}%',
        ),
        StatCard(
          title: 'Leave Pending',
          value: _pendingLeaves.toString(),
          icon: Icons.pending_actions_outlined,
          color: AppColors.warning,
          subtitle: 'Needs review',
        ),
      ],
    );
  }

  Widget _buildAttendanceChart() {
    final counts = _last7DayCounts;
    final labels = _last7Days.map((d) {
      final dt = DateTime.parse(d);
      return DateFormat('E').format(dt);
    }).toList();

    // Max Y should be at least 1 to avoid fl_chart assertion errors when no data
    final maxY = (_employees.length + 2).toDouble().clamp(5.0, double.infinity);

    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionHeader(
          title: 'Attendance Trend',
          subtitle: 'Last 7 days — unique employees present',
          trailing: _attendancePct >= 75
              ? _badge('Good', AppColors.success)
              : _badge('Low', AppColors.warning),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxY,
              barGroups: List.generate(7, (i) {
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: counts[i],
                      gradient: LinearGradient(
                        colors: [
                          AppColors.accent,
                          AppColors.accent.withValues(alpha: 0.6),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      width: 22,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(6)),
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: maxY,
                        color: AppColors.surfaceLight,
                      ),
                    ),
                  ],
                );
              }),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: maxY > 10 ? (maxY / 5).ceilToDouble() : 1,
                    getTitlesWidget: (v, _) => Text(
                      v.toInt().toString(),
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 10, color: AppColors.textMuted),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (v, _) {
                      final idx = v.toInt();
                      if (idx < 0 || idx >= labels.length) return const SizedBox();
                      final isToday = _last7Days[idx] == _todayStr;
                      return Text(
                        labels[idx],
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 11,
                          fontWeight:
                              isToday ? FontWeight.w700 : FontWeight.w400,
                          color: isToday
                              ? AppColors.accent
                              : AppColors.textSecondary,
                        ),
                      );
                    },
                  ),
                ),
                topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                show: true,
                getDrawingHorizontalLine: (_) =>
                    const FlLine(color: Color(0xFF1A2E4A), strokeWidth: 1),
                drawVerticalLine: false,
              ),
              borderData: FlBorderData(show: false),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    return BarTooltipItem(
                      '${rod.toY.toInt()} present\n${_last7Days[groupIndex]}',
                      GoogleFonts.spaceGrotesk(
                          fontSize: 11,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildMidRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _buildDeptChart()),
        const SizedBox(width: 20),
        Expanded(child: _buildTodayAttendanceList()),
      ],
    );
  }

  Widget _buildDeptChart() {
    final dept = _deptBreakdown;

    if (dept.isEmpty) {
      return GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionHeader(title: 'By Department'),
          const SizedBox(height: 40),
          Center(
            child: Text('No employee data',
                style: GoogleFonts.spaceGrotesk(
                    color: AppColors.textMuted, fontSize: 12)),
          ),
        ]),
      );
    }

    final colors = [
      AppColors.accent,
      AppColors.info,
      AppColors.warning,
      AppColors.error,
      AppColors.dept5,
      AppColors.dept2,
      AppColors.dept3,
    ];

    final entries = dept.entries.toList();

    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionHeader(
          title: 'By Department',
          subtitle: '${dept.length} teams',
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 160,
          child: PieChart(
            PieChartData(
              sections: entries.asMap().entries.map((entry) {
                final i = entry.key;
                final e = entry.value;
                final pct =
                    (_employees.isEmpty ? 0 : e.value / _employees.length * 100)
                        .toStringAsFixed(0);
                return PieChartSectionData(
                  value: e.value.toDouble(),
                  color: colors[i % colors.length],
                  radius: 50,
                  title: '$pct%',
                  titleStyle: GoogleFonts.spaceGrotesk(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary),
                );
              }).toList(),
              sectionsSpace: 3,
              centerSpaceRadius: 36,
            ),
          ),
        ),
        const SizedBox(height: 16),
        ...entries.asMap().entries.map((entry) {
          final i = entry.key;
          final e = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: colors[i % colors.length],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(e.key,
                    style: GoogleFonts.spaceGrotesk(
                        fontSize: 11, color: AppColors.textSecondary)),
              ),
              Text('${e.value}',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            ]),
          );
        }),
      ]),
    );
  }

  Widget _buildTodayAttendanceList() {
    final presentIds = _presentTodayIds;
    final todayRecords = _attendance
        .where((a) => a.date == _todayStr)
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time));

    // Absent employees = all employees not in presentIds
    final absentEmps = _employees
        .where((e) => !presentIds.contains(e.employeeId))
        .toList();

    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionHeader(
          title: "Today's Overview",
          subtitle: DateFormat('d MMM').format(DateTime.now()),
        ),
        const SizedBox(height: 16),

        // Present section
        if (todayRecords.isNotEmpty) ...[
          _sectionLabel('PRESENT', AppColors.success, todayRecords.length),
          const SizedBox(height: 8),
          ...todayRecords.take(4).map((a) {
            final emp = _findEmployee(a.employeeId);
            return _AttendanceRow(
              initials: emp?.initials ?? a.employeeId.substring(0, 2),
              name: emp?.name ?? a.employeeId,
              detail: 'In at ${a.time}',
              color: AppColors.success,
            );
          }),
          if (todayRecords.length > 4)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Text(
                '+${todayRecords.length - 4} more present',
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 11, color: AppColors.textMuted),
              ),
            ),
          const SizedBox(height: 12),
        ],

        // Absent section
        if (absentEmps.isNotEmpty) ...[
          _sectionLabel('ABSENT', AppColors.error, absentEmps.length),
          const SizedBox(height: 8),
          ...absentEmps.take(4).map((emp) => _AttendanceRow(
                initials: emp.initials,
                name: emp.name,
                detail: emp.department,
                color: AppColors.error,
              )),
          if (absentEmps.length > 4)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '+${absentEmps.length - 4} more absent',
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 11, color: AppColors.textMuted),
              ),
            ),
        ],

        if (todayRecords.isEmpty && absentEmps.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text('No employee data available',
                  style: GoogleFonts.spaceGrotesk(
                      color: AppColors.textMuted, fontSize: 12)),
            ),
          ),
      ]),
    );
  }

  Widget _buildPendingLeaves() {
    final pending = _leaves.where((l) => l.isPending).take(4).toList();
    if (pending.isEmpty) return const SizedBox.shrink();

    return GlassCard(
      borderColor: AppColors.warning.withValues(alpha: 0.3),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionHeader(
          title: 'Pending Leave Requests',
          subtitle: 'Awaiting your review',
          trailing: _badge(
              '${_leaves.where((l) => l.isPending).length} pending',
              AppColors.warning),
        ),
        const SizedBox(height: 16),
        ...pending.map((leave) {
          final emp = _findEmployee(leave.employeeId);
          int days = 1;
          try {
            final from = DateTime.parse(leave.fromDate);
            final to = DateTime.parse(leave.toDate);
            days = to.difference(from).inDays + 1;
          } catch (_) {}

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              EmployeeAvatar(
                  initials: emp?.initials ??
                      leave.employeeId.substring(0, 2).toUpperCase(),
                  size: 38,
                  color: AppColors.warning),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(emp?.name ?? leave.employeeId,
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary)),
                      Text(
                        '${leave.fromDate}  →  ${leave.toDate}  ($days day${days > 1 ? 's' : ''})',
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: 11, color: AppColors.textSecondary),
                      ),
                      Text(leave.reason,
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 11, color: AppColors.textMuted)),
                    ]),
              ),
              const SizedBox(width: 8),
              const StatusBadge(status: 'pending'),
            ]),
          );
        }),
      ]),
    );
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  Employee? _findEmployee(String id) {
    try {
      return _employees.firstWhere((e) => e.employeeId == id);
    } catch (_) {
      return null;
    }
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: GoogleFonts.spaceGrotesk(
              fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }

  Widget _sectionLabel(String label, Color color, int count) {
    return Row(children: [
      Container(
          width: 3, height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          )),
      const SizedBox(width: 8),
      Text(label,
          style: GoogleFonts.spaceGrotesk(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 1)),
      const SizedBox(width: 6),
      Text('($count)',
          style: GoogleFonts.spaceGrotesk(
              fontSize: 10, color: AppColors.textMuted)),
    ]);
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
  }
}

// ─── Small Reusable Row ───────────────────────────────────────────────────────

class _AttendanceRow extends StatelessWidget {
  final String initials;
  final String name;
  final String detail;
  final Color color;

  const _AttendanceRow({
    required this.initials,
    required this.name,
    required this.detail,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        EmployeeAvatar(initials: initials, size: 34, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary),
                overflow: TextOverflow.ellipsis),
            Text(detail,
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 10, color: AppColors.textMuted)),
          ]),
        ),
        Container(
          width: 8,
          height: 8,
          decoration:
              BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ]),
    );
  }
}