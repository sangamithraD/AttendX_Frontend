// lib/features/auth/login_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/shared_widgets.dart';
import '../../data/services/auth_service.dart';
import '../../core/constants/app_constants.dart';
import '../admin/admin_shell.dart';
import '../employee/employee_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  String _selectedRole = '';
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _selectRole(String role) {
    setState(() => _selectedRole = role);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background grid decoration
          Positioned.fill(child: _buildBackground()),
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: _selectedRole.isEmpty
                    ? _buildRoleSelector()
                    : _buildLoginForm(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return CustomPaint(painter: _GridPainter());
  }

  Widget _buildRoleSelector() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.accent.withOpacity(0.3)),
              ),
              child: const Icon(
                Icons.fingerprint,
                size: 56,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 28),
            Text(
              AppConstants.appName,
              style: GoogleFonts.syne(
                fontSize: 40,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Face Recognition Attendance System',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 56),
            Text(
              'SIGN IN AS',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 20),
            _RoleCard(
              icon: Icons.admin_panel_settings_outlined,
              title: 'Administrator',
              subtitle: 'Manage employees, attendance & leave',
              onTap: () => _selectRole(UserType.admin),
              accent: AppColors.accent,
            ),
            const SizedBox(height: 14),
            _RoleCard(
              icon: Icons.person_outline,
              title: 'Employee',
              subtitle: 'Mark attendance & request leave',
              onTap: () => _selectRole(UserType.employee),
              accent: AppColors.info,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    return _selectedRole == UserType.admin
        ? AdminLoginForm(onBack: () => setState(() => _selectedRole = ''))
        : EmployeeLoginForm(onBack: () => setState(() => _selectedRole = ''));
  }
}

// ─── Role Card ────────────────────────────────────────────────────────────────

class _RoleCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color accent;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.accent,
  });

  @override
  State<_RoleCard> createState() => _RoleCardState();
}

class _RoleCardState extends State<_RoleCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _hovered ? AppColors.surfaceLight : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _hovered
                  ? widget.accent.withOpacity(0.5)
                  : const Color(0xFF1A2E4A),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: widget.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(widget.icon, color: widget.accent, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: GoogleFonts.syne(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.subtitle,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: _hovered ? widget.accent : AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Admin Login Form ─────────────────────────────────────────────────────────

class AdminLoginForm extends StatefulWidget {
  final VoidCallback onBack;
  const AdminLoginForm({super.key, required this.onBack});

  @override
  State<AdminLoginForm> createState() => _AdminLoginFormState();
}

class _AdminLoginFormState extends State<AdminLoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final success = await auth.loginAdmin(_emailCtrl.text.trim(), _passCtrl.text);
    if (success && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AdminShell()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: widget.onBack,
                  child: Row(children: [
                    const Icon(Icons.arrow_back_ios, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text('Back', style: GoogleFonts.spaceGrotesk(
                      color: AppColors.textSecondary, fontSize: 13)),
                  ]),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.admin_panel_settings_outlined,
                      color: AppColors.accent, size: 28),
                ),
                const SizedBox(height: 20),
                Text('Admin Login', style: GoogleFonts.syne(
                  fontSize: 30, fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary, letterSpacing: -1)),
                const SizedBox(height: 6),
                Text('Access the admin control panel',
                    style: GoogleFonts.spaceGrotesk(
                        color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 36),
                AppTextField(
                  label: 'Email',
                  hint: 'admin@company.com',
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  prefix: const Icon(Icons.email_outlined,
                      color: AppColors.textMuted, size: 18),
                  validator: (v) => v!.isEmpty ? 'Enter email' : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Password',
                  controller: _passCtrl,
                  obscureText: _obscure,
                  prefix: const Icon(Icons.lock_outline,
                      color: AppColors.textMuted, size: 18),
                  suffix: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: AppColors.textMuted, size: 18),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                  validator: (v) => v!.isEmpty ? 'Enter password' : null,
                ),
                if (auth.error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.error.withOpacity(0.3)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.error_outline, color: AppColors.error, size: 16),
                      const SizedBox(width: 8),
                      Text(auth.error!,
                          style: GoogleFonts.spaceGrotesk(
                              color: AppColors.error, fontSize: 12)),
                    ]),
                  ),
                ],
                const SizedBox(height: 28),
                PrimaryButton(
                  label: 'Sign In',
                  onPressed: _login,
                  isLoading: auth.isLoading,
                  icon: Icons.login,
                ),
                const SizedBox(height: 20),
                Center(
                  child: Text(
                    'admin@company.com · admin123',
                    style: GoogleFonts.spaceGrotesk(
                        color: AppColors.textMuted, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Employee Login Form ──────────────────────────────────────────────────────

class EmployeeLoginForm extends StatefulWidget {
  final VoidCallback onBack;
  const EmployeeLoginForm({super.key, required this.onBack});

  @override
  State<EmployeeLoginForm> createState() => _EmployeeLoginFormState();
}

class _EmployeeLoginFormState extends State<EmployeeLoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final success =
        await auth.loginEmployee(_emailCtrl.text.trim(), _passCtrl.text);
    if (success && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const EmployeeShell()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: widget.onBack,
                  child: Row(children: [
                    const Icon(Icons.arrow_back_ios, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text('Back', style: GoogleFonts.spaceGrotesk(
                        color: AppColors.textSecondary, fontSize: 13)),
                  ]),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.info.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.person_outline,
                      color: AppColors.info, size: 28),
                ),
                const SizedBox(height: 20),
                Text('Employee Login', style: GoogleFonts.syne(
                    fontSize: 30, fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary, letterSpacing: -1)),
                const SizedBox(height: 6),
                Text('Use your company email to sign in',
                    style: GoogleFonts.spaceGrotesk(
                        color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 36),
                AppTextField(
                  label: 'Company Email',
                  hint: 'your.email@company.com',
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  prefix: const Icon(Icons.email_outlined,
                      color: AppColors.textMuted, size: 18),
                  validator: (v) => v!.isEmpty ? 'Enter email' : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Password',
                  hint: 'EMP001@emp123',
                  controller: _passCtrl,
                  obscureText: _obscure,
                  prefix: const Icon(Icons.lock_outline,
                      color: AppColors.textMuted, size: 18),
                  suffix: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: AppColors.textMuted, size: 18),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                  validator: (v) => v!.isEmpty ? 'Enter password' : null,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.info.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.info.withOpacity(0.2)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.info_outline, color: AppColors.info, size: 15),
                    const SizedBox(width: 8),
                    Expanded(child: Text(
                      'Password format: EmployeeID + @emp123\nExample: EMP001@emp123',
                      style: GoogleFonts.spaceGrotesk(
                          color: AppColors.info, fontSize: 11),
                    )),
                  ]),
                ),
                if (auth.error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.error.withOpacity(0.3)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.error_outline, color: AppColors.error, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(auth.error!,
                          style: GoogleFonts.spaceGrotesk(
                              color: AppColors.error, fontSize: 12))),
                    ]),
                  ),
                ],
                const SizedBox(height: 28),
                PrimaryButton(
                  label: 'Sign In',
                  onPressed: _login,
                  isLoading: auth.isLoading,
                  icon: Icons.login,
                  color: AppColors.info,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Background Grid Painter ──────────────────────────────────────────────────

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1A2E4A).withOpacity(0.4)
      ..strokeWidth = 0.5;

    const spacing = 40.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    // Accent glow top-right
    final gradient = RadialGradient(
      colors: [AppColors.accent.withOpacity(0.06), Colors.transparent],
      radius: 0.8,
      center: const Alignment(0.9, -0.7),
    );
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
