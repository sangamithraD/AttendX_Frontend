// lib/features/admin/leave/leave_requests_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';

class LeaveRequestsScreen extends StatefulWidget {
  const LeaveRequestsScreen({super.key});

  @override
  State<LeaveRequestsScreen> createState() => _LeaveRequestsScreenState();
}

class _LeaveRequestsScreenState extends State<LeaveRequestsScreen>
    with SingleTickerProviderStateMixin {
  final _api = ApiService();
  late TabController _tabCtrl;
  List<LeaveRequest> _allRequests = [];
  List<Employee> _employees = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _api.getAllLeaveRequests(),
        _api.getEmployees(),
      ]);
      if (mounted) {
        setState(() {
          _allRequests = results[0] as List<LeaveRequest>;
          _employees = results[1] as List<Employee>;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<LeaveRequest> _filteredRequests(String filter) {
    if (filter == 'all') return _allRequests;
    return _allRequests.where((r) => r.status.toLowerCase() == filter).toList();
  }

  Employee? _getEmployee(String empId) {
    try {
      return _employees.firstWhere((e) => e.employeeId == empId);
    } catch (_) {
      return null;
    }
  }

  Future<void> _updateStatus(String requestId, String status) async {
    try {
      await _api.updateLeaveStatus(requestId: requestId, status: status);
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Leave request ${status}d',
                style: GoogleFonts.spaceGrotesk()),
            backgroundColor: status == 'approved'
                ? AppColors.success : AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update status',
              style: GoogleFonts.spaceGrotesk()),
              backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.accent));
    }

    return Column(children: [
      Container(
        color: AppColors.sidebar,
        child: TabBar(
          controller: _tabCtrl,
          labelColor: AppColors.accent,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.accent,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: GoogleFonts.spaceGrotesk(
              fontSize: 12, fontWeight: FontWeight.w600),
          unselectedLabelStyle: GoogleFonts.spaceGrotesk(fontSize: 12),
          tabs: [
            _buildTab('All', _allRequests.length),
            _buildTab('Pending',
                _allRequests.where((r) => r.isPending).length,
                color: AppColors.warning),
            _buildTab('Approved',
                _allRequests.where((r) => r.isApproved).length,
                color: AppColors.success),
            _buildTab('Rejected',
                _allRequests.where((r) => r.isRejected).length,
                color: AppColors.error),
          ],
        ),
      ),
      Expanded(
        child: TabBarView(
          controller: _tabCtrl,
          children: ['all', 'pending', 'approved', 'rejected']
              .map((filter) => _buildList(filter))
              .toList(),
        ),
      ),
    ]);
  }

  Tab _buildTab(String label, int count, {Color? color}) {
    return Tab(
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(label),
        if (count > 0) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: (color ?? AppColors.accent).withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count',
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 10, fontWeight: FontWeight.w700,
                    color: color ?? AppColors.accent)),
          ),
        ],
      ]),
    );
  }

  Widget _buildList(String filter) {
    final requests = _filteredRequests(filter);
    if (requests.isEmpty) {
      return EmptyState(
        icon: Icons.event_note_outlined,
        title: 'No ${filter == 'all' ? '' : filter} requests',
        subtitle: 'Leave requests will appear here',
      );
    }
    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      onRefresh: _loadData,
      child: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: requests.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, i) => _LeaveRequestCard(
          request: requests[i],
          employee: _getEmployee(requests[i].employeeId),
          onApprove: requests[i].isPending
              ? () => _updateStatus(requests[i].requestId, 'approved')
              : null,
          onReject: requests[i].isPending
              ? () => _updateStatus(requests[i].requestId, 'rejected')
              : null,
        ),
      ),
    );
  }
}

class _LeaveRequestCard extends StatelessWidget {
  final LeaveRequest request;
  final Employee? employee;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  const _LeaveRequestCard({
    required this.request,
    this.employee,
    this.onApprove,
    this.onReject,
  });

  int get _days {
    try {
      final from = DateTime.parse(request.fromDate);
      final to = DateTime.parse(request.toDate);
      return to.difference(from).inDays + 1;
    } catch (_) {
      return 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final emp = employee;
    final isPending = request.isPending;

    return GlassCard(
      borderColor: isPending ? AppColors.warning.withOpacity(0.25) : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          EmployeeAvatar(
            initials: emp?.initials ?? request.employeeId.substring(0, 2),
            size: 44,
            color: isPending ? AppColors.warning : AppColors.textSecondary,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(emp?.name ?? request.employeeId,
                  style: GoogleFonts.syne(fontSize: 15,
                      fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              if (emp != null)
                Text('${request.employeeId} · ${emp.department}',
                    style: GoogleFonts.spaceGrotesk(
                        fontSize: 11, color: AppColors.textSecondary)),
            ]),
          ),
          StatusBadge(status: request.status),
        ]),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(children: [
            _DateBlock(label: 'FROM', date: request.fromDate),
            Expanded(
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.arrow_forward, size: 16,
                    color: AppColors.textMuted),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('$_days day${_days > 1 ? 's' : ''}',
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 11, fontWeight: FontWeight.w600,
                          color: AppColors.accent)),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.arrow_forward, size: 16,
                    color: AppColors.textMuted),
              ]),
            ),
            _DateBlock(label: 'TO', date: request.toDate),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Icon(Icons.notes_outlined, size: 15, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Text('${request.requestId}  ·  ',
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 11, color: AppColors.textMuted)),
          Expanded(child: Text(request.reason,
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 12, color: AppColors.textSecondary))),
        ]),
        if (isPending) ...[
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onReject,
                icon: const Icon(Icons.close, size: 16),
                label: Text('Reject', style: GoogleFonts.spaceGrotesk(
                    fontSize: 13, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onApprove,
                icon: const Icon(Icons.check, size: 16, color: AppColors.primary),
                label: Text('Approve', style: GoogleFonts.spaceGrotesk(
                    fontSize: 13, fontWeight: FontWeight.w600,
                    color: AppColors.primary)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ]),
        ],
      ]),
    );
  }
}

class _DateBlock extends StatelessWidget {
  final String label;
  final String date;
  const _DateBlock({required this.label, required this.date});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: GoogleFonts.spaceGrotesk(
          fontSize: 9, fontWeight: FontWeight.w700,
          color: AppColors.textMuted, letterSpacing: 1.2)),
      const SizedBox(height: 3),
      Text(date, style: GoogleFonts.spaceGrotesk(
          fontSize: 12, fontWeight: FontWeight.w600,
          color: AppColors.textPrimary)),
    ]);
  }
}
