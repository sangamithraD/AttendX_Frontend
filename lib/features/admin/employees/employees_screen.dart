// lib/features/admin/employees/employees_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final _api = ApiService();
  final _searchCtrl = TextEditingController();
  List<Employee> _employees = [];
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadEmployees({String search = ''}) async {
    setState(() => _loading = true);
    try {
      final employees = await _api.getEmployees(search: search);
      if (mounted) setState(() { _employees = employees; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearch(String q) {
    setState(() => _searchQuery = q);
    _loadEmployees(search: q);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search bar
        Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          decoration: const BoxDecoration(
            color: AppColors.sidebar,
            border: Border(bottom: BorderSide(color: Color(0xFF1A2E4A))),
          ),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onChanged: _onSearch,
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 14, color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search by name, ID, department...',
                  hintStyle: GoogleFonts.spaceGrotesk(
                      color: AppColors.textMuted, fontSize: 13),
                  prefixIcon: const Icon(Icons.search,
                      color: AppColors.textMuted, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear,
                              color: AppColors.textMuted, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            _onSearch('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.surfaceLight,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF1A2E4A)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF1A2E4A)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF1A2E4A)),
              ),
              child: Text(
                '${_employees.length} employees',
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
          ]),
        ),
        // List
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.accent))
              : _employees.isEmpty
                  ? const EmptyState(
                      icon: Icons.people_outline,
                      title: 'No employees found',
                      subtitle: 'Try a different search term',
                    )
                  : RefreshIndicator(
                      color: AppColors.accent,
                      backgroundColor: AppColors.surface,
                      onRefresh: () => _loadEmployees(search: _searchQuery),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(24),
                        itemCount: _employees.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) =>
                            _EmployeeCard(employee: _employees[i]),
                      ),
                    ),
        ),
      ],
    );
  }
}

class _EmployeeCard extends StatefulWidget {
  final Employee employee;
  const _EmployeeCard({required this.employee});

  @override
  State<_EmployeeCard> createState() => _EmployeeCardState();
}

class _EmployeeCardState extends State<_EmployeeCard> {
  bool _expanded = false;

  Color get _deptColor {
    const deptColors = {
      'IT': AppColors.accent,
      'HR': AppColors.info,
      'Finance': AppColors.warning,
      'Marketing': AppColors.dept5,
      'Sales': AppColors.error,
      'Admin': AppColors.dept2,
      'Operations': AppColors.dept3,
      'Testing': AppColors.dept4,
      'Support': AppColors.success,
    };
    return deptColors[widget.employee.department] ?? AppColors.textSecondary;
  }

  @override
  Widget build(BuildContext context) {
    final emp = widget.employee;
    return GlassCard(
      padding: EdgeInsets.zero,
      borderColor: _expanded ? AppColors.accent.withOpacity(0.3) : null,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                EmployeeAvatar(initials: emp.initials, size: 48, color: _deptColor),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(emp.name,
                            style: GoogleFonts.syne(
                                fontSize: 15, fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: _deptColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(emp.employeeId,
                              style: GoogleFonts.spaceGrotesk(
                                  fontSize: 10, fontWeight: FontWeight.w700,
                                  color: _deptColor)),
                        ),
                      ]),
                      const SizedBox(height: 3),
                      Text(emp.email,
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _deptColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(emp.department,
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 11, fontWeight: FontWeight.w600,
                          color: _deptColor)),
                ),
                const SizedBox(width: 8),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  color: AppColors.textSecondary, size: 20),
              ]),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1, color: Color(0xFF1A2E4A)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                _DetailRow(icon: Icons.phone_outlined, label: 'Phone', value: emp.phone),
                const SizedBox(height: 10),
                _DetailRow(icon: Icons.beach_access_outlined, label: 'Leave Remaining',
                    value: '${emp.leaveRemaining} days'),
                const SizedBox(height: 10),
                _DetailRow(icon: Icons.image_outlined, label: 'Photo',
                    value: emp.imageName),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, size: 16, color: AppColors.textMuted),
      const SizedBox(width: 10),
      Text('$label: ',
          style: GoogleFonts.spaceGrotesk(
              fontSize: 12, color: AppColors.textSecondary)),
      Expanded(
        child: Text(value,
            style: GoogleFonts.spaceGrotesk(
                fontSize: 12, fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
      ),
    ]);
  }
}