// lib/features/employee/notifications/notifications_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import '../../../data/services/auth_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _api = ApiService();
  bool _loading = true;
  List<LeaveRequest> _requests = [];
  List<AttendanceRecord> _attendance = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final emp = context.read<AuthProvider>().currentEmployee;
    if (emp == null) return;
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _api.getEmployeeLeaveRequests(emp.employeeId),
        _api.getAttendance(),
      ]);
      if (mounted) {
        final leaves = results[0] as List<LeaveRequest>;
        final allAtt = results[1] as List<AttendanceRecord>;
        setState(() {
          _requests =
              leaves..sort((a, b) => b.requestId.compareTo(a.requestId));
          _attendance = allAtt
              .where((a) => a.employeeId == emp.employeeId)
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Build a merged notification list from leave requests + attendance
  List<_Notification> get _notifications {
    final notifs = <_Notification>[];

    // Leave status notifications
    for (final req in _requests) {
      if (req.isApproved) {
        notifs.add(_Notification(
          type: _NotifType.leaveApproved,
          title: 'Leave Approved ✅',
          body: 'Your leave from ${req.fromDate} to ${req.toDate} has been approved.',
          requestId: req.requestId,
          time: req.requestId,
          color: AppColors.success,
          icon: Icons.check_circle_outline,
        ));
      } else if (req.isRejected) {
        notifs.add(_Notification(
          type: _NotifType.leaveRejected,
          title: 'Leave Rejected ❌',
          body:
              'Your leave request (${req.requestId}) from ${req.fromDate} to ${req.toDate} was rejected.',
          requestId: req.requestId,
          time: req.requestId,
          color: AppColors.error,
          icon: Icons.cancel_outlined,
        ));
      } else if (req.isPending) {
        notifs.add(_Notification(
          type: _NotifType.leavePending,
          title: 'Leave Pending Review 🕐',
          body:
              'Your leave request (${req.requestId}) for ${req.fromDate} to ${req.toDate} is awaiting admin review.',
          requestId: req.requestId,
          time: req.requestId,
          color: AppColors.warning,
          icon: Icons.pending_outlined,
        ));
      }
    }

    // Recent attendance notifications (last 5)
    for (final att in _attendance.take(5)) {
      notifs.add(_Notification(
        type: _NotifType.attendanceMarked,
        title: 'Attendance Marked 📍',
        body: 'You were marked Present on ${att.date} at ${att.time}.',
        requestId: att.date,
        time: att.date,
        color: AppColors.info,
        icon: Icons.fingerprint,
      ));
    }

    return notifs;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.info));
    }

    final notifs = _notifications;

    return Column(children: [
      _buildHeader(notifs.length),
      Expanded(
        child: notifs.isEmpty
            ? const EmptyState(
                icon: Icons.notifications_none_outlined,
                title: 'No notifications',
                subtitle:
                    'Leave request updates and attendance marks will appear here',
              )
            : RefreshIndicator(
                color: AppColors.info,
                backgroundColor: AppColors.surface,
                onRefresh: _loadData,
                child: ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: notifs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _NotificationCard(notif: notifs[i]),
                ),
              ),
      ),
    ]);
  }

  Widget _buildHeader(int count) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      decoration: const BoxDecoration(
        color: AppColors.sidebar,
        border: Border(bottom: BorderSide(color: Color(0xFF1A2E4A))),
      ),
      child: Row(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Notifications', style: GoogleFonts.syne(
              fontSize: 16, fontWeight: FontWeight.w700,
              color: AppColors.textPrimary)),
          Text('$count updates for you',
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 11, color: AppColors.textSecondary)),
        ]),
        const Spacer(),
        // Summary chips
        _HeaderChip(
          label: 'Approved',
          count: _requests.where((r) => r.isApproved).length,
          color: AppColors.success,
        ),
        const SizedBox(width: 8),
        _HeaderChip(
          label: 'Pending',
          count: _requests.where((r) => r.isPending).length,
          color: AppColors.warning,
        ),
      ]),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _HeaderChip(
      {required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text('$count $label',
          style: GoogleFonts.spaceGrotesk(
              fontSize: 10, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

// ─── Notification Data ────────────────────────────────────────────────────────

enum _NotifType { leaveApproved, leaveRejected, leavePending, attendanceMarked }

class _Notification {
  final _NotifType type;
  final String title;
  final String body;
  final String requestId;
  final String time;
  final Color color;
  final IconData icon;

  _Notification({
    required this.type,
    required this.title,
    required this.body,
    required this.requestId,
    required this.time,
    required this.color,
    required this.icon,
  });
}

// ─── Notification Card ────────────────────────────────────────────────────────

class _NotificationCard extends StatelessWidget {
  final _Notification notif;
  const _NotificationCard({required this.notif});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderColor: notif.color.withOpacity(0.2),
      padding: const EdgeInsets.all(16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: notif.color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(notif.icon, color: notif.color, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(notif.title,
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 13, fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: notif.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(_typeLabel,
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 9, fontWeight: FontWeight.w700,
                          color: notif.color, letterSpacing: 0.5)),
                ),
              ]),
              const SizedBox(height: 6),
              Text(notif.body,
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 12, color: AppColors.textSecondary,
                      height: 1.5)),
              const SizedBox(height: 8),
              Text(notif.requestId,
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 10, color: AppColors.textMuted)),
            ],
          ),
        ),
      ]),
    );
  }

  String get _typeLabel {
    switch (notif.type) {
      case _NotifType.leaveApproved:
        return 'LEAVE';
      case _NotifType.leaveRejected:
        return 'LEAVE';
      case _NotifType.leavePending:
        return 'LEAVE';
      case _NotifType.attendanceMarked:
        return 'ATTENDANCE';
    }
  }
}
