// lib/features/employee/leave/request_leave_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import '../../../data/services/auth_service.dart';

class RequestLeaveScreen extends StatefulWidget {
  const RequestLeaveScreen({super.key});

  @override
  State<RequestLeaveScreen> createState() => _RequestLeaveScreenState();
}

class _RequestLeaveScreenState extends State<RequestLeaveScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
        color: AppColors.sidebar,
        child: TabBar(
          controller: _tabCtrl,
          labelColor: AppColors.info,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.info,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: GoogleFonts.spaceGrotesk(
              fontSize: 13, fontWeight: FontWeight.w600),
          unselectedLabelStyle: GoogleFonts.spaceGrotesk(fontSize: 13),
          tabs: const [
            Tab(text: 'New Request'),
            Tab(text: 'My Requests'),
          ],
        ),
      ),
      Expanded(
        child: TabBarView(
          controller: _tabCtrl,
          children: [
            _NewLeaveForm(onSubmitted: () => _tabCtrl.animateTo(1)),
            const _MyLeaveList(),
          ],
        ),
      ),
    ]);
  }
}

// ─── New Leave Request Form ───────────────────────────────────────────────────

class _NewLeaveForm extends StatefulWidget {
  final VoidCallback onSubmitted;
  const _NewLeaveForm({required this.onSubmitted});

  @override
  State<_NewLeaveForm> createState() => _NewLeaveFormState();
}

class _NewLeaveFormState extends State<_NewLeaveForm> {
  final _formKey = GlobalKey<FormState>();
  final _api = ApiService();
  final _reasonCtrl = TextEditingController();

  DateTime? _fromDate;
  DateTime? _toDate;
  bool _submitting = false;
  String? _successMsg;
  String? _errorMsg;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isFrom) async {
    final now = DateTime.now();
    final initial = isFrom
        ? (_fromDate ?? now)
        : (_toDate ?? (_fromDate ?? now));
    final first = isFrom ? now : (_fromDate ?? now);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(now.year + 1),
      builder: (_, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.info,
            surface: AppColors.surface,
            onSurface: AppColors.textPrimary,
          ),
          dialogBackgroundColor: AppColors.surface,
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
          if (_toDate != null && _toDate!.isBefore(picked)) {
            _toDate = picked;
          }
        } else {
          _toDate = picked;
        }
      });
    }
  }

  int get _leaveDays {
    if (_fromDate == null || _toDate == null) return 0;
    return _toDate!.difference(_fromDate!).inDays + 1;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fromDate == null || _toDate == null) {
      setState(() => _errorMsg = 'Please select both from and to dates');
      return;
    }

    final emp = context.read<AuthProvider>().currentEmployee;
    if (emp == null) return;

    if (_leaveDays > emp.leaveRemaining) {
      setState(() =>
          _errorMsg = 'You only have ${emp.leaveRemaining} leave days remaining');
      return;
    }

    setState(() {
      _submitting = true;
      _errorMsg = null;
      _successMsg = null;
    });

    try {
      final result = await _api.submitLeaveRequest(
        employeeId: emp.employeeId,
        fromDate: DateFormat('yyyy-MM-dd').format(_fromDate!),
        toDate: DateFormat('yyyy-MM-dd').format(_toDate!),
        reason: _reasonCtrl.text.trim(),
      );

      if (mounted) {
        setState(() {
          _successMsg =
              'Leave request submitted! (${result['request_id'] ?? ''})';
          _submitting = false;
          _fromDate = null;
          _toDate = null;
          _reasonCtrl.clear();
        });
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) widget.onSubmitted();
        });
      }
    } catch (e) {
      setState(() {
        _errorMsg = 'Failed to submit. Check server connection.';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final emp = context.watch<AuthProvider>().currentEmployee;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Leave balance card
          if (emp != null)
            GlassCard(
              borderColor: AppColors.info.withOpacity(0.3),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.info.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.beach_access_outlined,
                      color: AppColors.info, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Leave Balance',
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: 12, color: AppColors.textSecondary)),
                    Row(crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text('${emp.leaveRemaining}',
                              style: GoogleFonts.syne(
                                  fontSize: 28, fontWeight: FontWeight.w700,
                                  color: AppColors.info)),
                          const SizedBox(width: 6),
                          Text('days remaining',
                              style: GoogleFonts.spaceGrotesk(
                                  fontSize: 13, color: AppColors.textSecondary)),
                        ]),
                  ],
                )),
                if (_leaveDays > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(children: [
                      Text('$_leaveDays',
                          style: GoogleFonts.syne(
                              fontSize: 20, fontWeight: FontWeight.w700,
                              color: AppColors.warning)),
                      Text('requested',
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 9, color: AppColors.warning)),
                    ]),
                  ),
              ]),
            ),
          const SizedBox(height: 24),

          // Date pickers
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Select Dates', style: GoogleFonts.syne(
                    fontSize: 15, fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: _DatePickerButton(
                    label: 'From Date',
                    date: _fromDate,
                    onTap: () => _pickDate(true),
                  )),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.arrow_forward,
                          size: 16, color: AppColors.textMuted),
                    ),
                  ),
                  Expanded(child: _DatePickerButton(
                    label: 'To Date',
                    date: _toDate,
                    onTap: () => _pickDate(false),
                  )),
                ]),
                if (_leaveDays > 0) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.info.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.calendar_today_outlined,
                            size: 14, color: AppColors.info),
                        const SizedBox(width: 8),
                        Text(
                          '$_leaveDays working day${_leaveDays > 1 ? 's' : ''} selected',
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 12, fontWeight: FontWeight.w600,
                              color: AppColors.info),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Reason
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Reason for Leave', style: GoogleFonts.syne(
                    fontSize: 15, fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
                const SizedBox(height: 14),
                // Quick reason chips
                Wrap(spacing: 8, runSpacing: 8,
                    children: ['Sick Leave', 'Medical', 'Family Function',
                      'Personal Work', 'Vacation', 'Emergency'].map((r) {
                      return GestureDetector(
                        onTap: () => setState(() => _reasonCtrl.text = r),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: _reasonCtrl.text == r
                                ? AppColors.info.withOpacity(0.15)
                                : AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _reasonCtrl.text == r
                                  ? AppColors.info.withOpacity(0.5)
                                  : const Color(0xFF1A2E4A),
                            ),
                          ),
                          child: Text(r, style: GoogleFonts.spaceGrotesk(
                              fontSize: 12,
                              color: _reasonCtrl.text == r
                                  ? AppColors.info
                                  : AppColors.textSecondary,
                              fontWeight: _reasonCtrl.text == r
                                  ? FontWeight.w600 : FontWeight.w400)),
                        ),
                      );
                    }).toList()),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Reason (required)',
                  hint: 'Describe your reason...',
                  controller: _reasonCtrl,
                  maxLines: 3,
                  validator: (v) =>
                      v!.trim().isEmpty ? 'Please provide a reason' : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Status messages
          if (_successMsg != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.success.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.check_circle_outline,
                    color: AppColors.success, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(_successMsg!,
                    style: GoogleFonts.spaceGrotesk(
                        color: AppColors.success, fontSize: 13))),
              ]),
            ),
          if (_errorMsg != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.error.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(_errorMsg!,
                    style: GoogleFonts.spaceGrotesk(
                        color: AppColors.error, fontSize: 13))),
              ]),
            ),
          const SizedBox(height: 24),

          PrimaryButton(
            label: 'Submit Leave Request',
            onPressed: _submit,
            isLoading: _submitting,
            icon: Icons.send_outlined,
            color: AppColors.info,
          ),
          const SizedBox(height: 40),
        ]),
      ),
    );
  }
}

class _DatePickerButton extends StatelessWidget {
  final String label;
  final DateTime? date;
  final VoidCallback onTap;

  const _DatePickerButton({
    required this.label,
    this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: date != null
                ? AppColors.info.withOpacity(0.4)
                : const Color(0xFF1A2E4A),
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: GoogleFonts.spaceGrotesk(
              fontSize: 10, fontWeight: FontWeight.w600,
              color: AppColors.textMuted, letterSpacing: 0.5)),
          const SizedBox(height: 6),
          Row(children: [
            Icon(Icons.calendar_month_outlined,
                size: 14,
                color: date != null ? AppColors.info : AppColors.textMuted),
            const SizedBox(width: 6),
            Text(
              date != null
                  ? DateFormat('dd MMM yyyy').format(date!)
                  : 'Select date',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 12,
                fontWeight: date != null ? FontWeight.w600 : FontWeight.w400,
                color: date != null
                    ? AppColors.textPrimary
                    : AppColors.textMuted,
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

// ─── My Leave Requests List ───────────────────────────────────────────────────

class _MyLeaveList extends StatefulWidget {
  const _MyLeaveList();

  @override
  State<_MyLeaveList> createState() => _MyLeaveListState();
}

class _MyLeaveListState extends State<_MyLeaveList> {
  final _api = ApiService();
  bool _loading = true;
  List<LeaveRequest> _requests = [];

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
      final requests = await _api.getEmployeeLeaveRequests(emp.employeeId);
      if (mounted) {
        setState(() {
          _requests = requests..sort((a, b) => b.requestId.compareTo(a.requestId));
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.info));
    }

    if (_requests.isEmpty) {
      return const EmptyState(
        icon: Icons.event_available_outlined,
        title: 'No leave requests yet',
        subtitle: 'Submit a new leave request from the New Request tab',
      );
    }

    return RefreshIndicator(
      color: AppColors.info,
      backgroundColor: AppColors.surface,
      onRefresh: _loadData,
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: _requests.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _LeaveCard(request: _requests[i]),
      ),
    );
  }
}

class _LeaveCard extends StatelessWidget {
  final LeaveRequest request;
  const _LeaveCard({required this.request});

  int get _days {
    try {
      final from = DateTime.parse(request.fromDate);
      final to = DateTime.parse(request.toDate);
      return to.difference(from).inDays + 1;
    } catch (_) {
      return 1;
    }
  }

  Color get _statusColor {
    if (request.isApproved) return AppColors.success;
    if (request.isRejected) return AppColors.error;
    return AppColors.warning;
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderColor: _statusColor.withOpacity(0.2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(request.requestId,
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 10, fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary)),
          ),
          const Spacer(),
          StatusBadge(status: request.status),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _Block(
              label: 'FROM', value: request.fromDate,
              icon: Icons.calendar_today_outlined)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(children: [
              const Icon(Icons.arrow_forward, size: 14,
                  color: AppColors.textMuted),
              Text('$_days d', style: GoogleFonts.spaceGrotesk(
                  fontSize: 9, color: AppColors.textMuted)),
            ]),
          ),
          Expanded(child: _Block(
              label: 'TO', value: request.toDate,
              icon: Icons.event_outlined)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          const Icon(Icons.notes_outlined, size: 13, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Expanded(child: Text(request.reason,
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 12, color: AppColors.textSecondary))),
        ]),
        if (request.isRejected) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.error.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(children: [
              const Icon(Icons.info_outline, size: 13, color: AppColors.error),
              const SizedBox(width: 8),
              Text('This request was rejected by admin',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 11, color: AppColors.error)),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _Block extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _Block({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(children: [
        Icon(icon, size: 13, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: GoogleFonts.spaceGrotesk(
              fontSize: 9, fontWeight: FontWeight.w700,
              color: AppColors.textMuted, letterSpacing: 0.8)),
          Text(value, style: GoogleFonts.spaceGrotesk(
              fontSize: 12, fontWeight: FontWeight.w600,
              color: AppColors.textPrimary)),
        ]),
      ]),
    );
  }
}