// lib/features/employee/attendance/attendance_history_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import '../../../data/services/auth_service.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  final _api = ApiService();
  bool _loading = true;
  List<AttendanceRecord> _myAttendance = [];
  String _selectedMonth = '';

  @override
  void initState() {
    super.initState();
    _selectedMonth = DateFormat('yyyy-MM').format(DateTime.now());
    _loadData();
  }

  Future<void> _loadData() async {
    final emp = context.read<AuthProvider>().currentEmployee;
    if (emp == null) return;
    setState(() => _loading = true);
    try {
      final all = await _api.getAttendance();
      if (mounted) {
        setState(() {
          _myAttendance =
              all.where((a) => a.employeeId == emp.employeeId).toList()
                ..sort((a, b) => b.date.compareTo(a.date));
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<AttendanceRecord> get _filteredRecords {
    return _myAttendance
        .where((a) => a.date.startsWith(_selectedMonth))
        .toList();
  }

  List<String> get _availableMonths {
    final months = <String>{};
    for (final a in _myAttendance) {
      months.add(a.date.substring(0, 7));
    }
    final current = DateFormat('yyyy-MM').format(DateTime.now());
    months.add(current);
    final sorted = months.toList()..sort((a, b) => b.compareTo(a));
    return sorted;
  }

  int get _workingDays {
    // Approximate working days for selected month
    final parts = _selectedMonth.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    int workDays = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      final dt = DateTime(year, month, d);
      if (dt.weekday != DateTime.saturday && dt.weekday != DateTime.sunday) {
        if (!dt.isAfter(DateTime.now())) workDays++;
      }
    }
    return workDays;
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      _buildMonthSelector(),
      _buildSummaryBar(),
      Expanded(child: _buildList()),
    ]);
  }

  Widget _buildMonthSelector() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      color: AppColors.sidebar,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _availableMonths.map((m) {
            final selected = m == _selectedMonth;
            final dt = DateTime.parse('$m-01');
            final label = DateFormat('MMM yyyy').format(dt);
            return GestureDetector(
              onTap: () => setState(() => _selectedMonth = m),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.info
                      : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? AppColors.info
                        : const Color(0xFF1A2E4A),
                  ),
                ),
                child: Text(label,
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    )),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSummaryBar() {
    final records = _filteredRecords;
    final present = records.length;
    final workDays = _workingDays;
    final absent = (workDays - present).clamp(0, workDays);
    final pct = workDays > 0
        ? (present / workDays * 100).clamp(0, 100).toStringAsFixed(0)
        : '0';

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      padding: const EdgeInsets.all(0),
      child: Column(children: [
        const SizedBox(height: 16),
        Row(children: [
          _SummaryChip(label: 'Present', value: '$present',
              color: AppColors.success),
          const SizedBox(width: 10),
          _SummaryChip(label: 'Absent', value: '$absent',
              color: AppColors.error),
          const SizedBox(width: 10),
          _SummaryChip(label: 'Working Days', value: '$workDays',
              color: AppColors.info),
          const SizedBox(width: 10),
          _SummaryChip(label: 'Attendance %', value: '$pct%',
              color: AppColors.warning),
        ]),
        const SizedBox(height: 14),
        // Progress bar
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: workDays > 0 ? present / workDays : 0,
            minHeight: 8,
            backgroundColor: AppColors.surfaceLight,
            valueColor: AlwaysStoppedAnimation(
              present / (workDays > 0 ? workDays : 1) >= 0.75
                  ? AppColors.success
                  : AppColors.warning,
            ),
          ),
        ),
        const SizedBox(height: 16),
      ]),
    );
  }

  Widget _buildList() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.info));
    }

    final records = _filteredRecords;

    if (records.isEmpty) {
      return const EmptyState(
        icon: Icons.event_busy_outlined,
        title: 'No attendance records',
        subtitle: 'No attendance found for this month',
      );
    }

    return RefreshIndicator(
      color: AppColors.info,
      backgroundColor: AppColors.surface,
      onRefresh: _loadData,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        itemCount: records.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _AttendanceRow(record: records[i]),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _SummaryChip(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(children: [
          Text(value,
              style: GoogleFonts.syne(
                  fontSize: 18, fontWeight: FontWeight.w700, color: color)),
          const SizedBox(height: 3),
          Text(label,
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 9, color: AppColors.textSecondary),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}

class _AttendanceRow extends StatelessWidget {
  final AttendanceRecord record;
  const _AttendanceRow({required this.record});

  @override
  Widget build(BuildContext context) {
    DateTime? dt;
    String dayName = '';
    String dayNum = '';
    String monthName = '';

    try {
      dt = DateTime.parse(record.date);
      dayName = DateFormat('EEE').format(dt);
      dayNum = DateFormat('d').format(dt);
      monthName = DateFormat('MMM').format(dt);
    } catch (_) {}

    final isWeekend = dt != null &&
        (dt.weekday == DateTime.saturday || dt.weekday == DateTime.sunday);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.success.withOpacity(0.2),
        ),
      ),
      child: Row(children: [
        // Date block
        Container(
          width: 50,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isWeekend
                ? AppColors.surfaceLight
                : AppColors.success.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(children: [
            Text(dayName.toUpperCase(),
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 9, fontWeight: FontWeight.w700,
                    color: AppColors.textMuted, letterSpacing: 0.5)),
            Text(dayNum,
                style: GoogleFonts.syne(fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: isWeekend
                        ? AppColors.textMuted
                        : AppColors.success)),
            Text(monthName,
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 9, color: AppColors.textSecondary)),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(record.date,
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 13, fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
            Row(children: [
              const Icon(Icons.access_time_outlined,
                  size: 12, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text('Checked in: ${record.time}',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 11, color: AppColors.textSecondary)),
            ]),
          ]),
        ),
        StatusBadge(status: record.status),
      ]),
    );
  }
}
