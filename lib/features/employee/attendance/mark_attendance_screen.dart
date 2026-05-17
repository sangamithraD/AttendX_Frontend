// lib/features/employee/attendance/mark_attendance_screen.dart

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../data/models/models.dart';
import '../../../data/services/api_service.dart';
import '../../../data/services/auth_service.dart';

// NOTE: dart:io and File removed — use XFile + Uint8List for Flutter Web compatibility.

enum AttendanceState { idle, processing, success, failed, alreadyMarked }

class MarkAttendanceScreen extends StatefulWidget {
  const MarkAttendanceScreen({super.key});

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen>
    with SingleTickerProviderStateMixin {
  final _api = ApiService();
  final _picker = ImagePicker();

  // Store image as bytes (works on web + mobile) instead of File
  Uint8List? _capturedBytes;
  String _capturedFileName = 'photo.jpg';

  AttendanceState _state = AttendanceState.idle;
  FaceRecognitionResult? _result;
  String? _errorMessage;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _captureImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 800,
        preferredCameraDevice: CameraDevice.front,
      );
      if (picked != null) {
        // Read bytes — works on both web and mobile
        final bytes = await picked.readAsBytes();
        final name = picked.name.isNotEmpty ? picked.name : 'photo.jpg';
        setState(() {
          _capturedBytes = bytes;
          _capturedFileName = name;
          _state = AttendanceState.idle;
          _result = null;
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() => _errorMessage = 'Could not access camera/gallery');
    }
  }

  Future<void> _submitForRecognition() async {
    if (_capturedBytes == null) {
      setState(() => _errorMessage = 'Please capture or upload a photo first');
      return;
    }

    setState(() {
      _state = AttendanceState.processing;
      _errorMessage = null;
    });

    try {
      // FIX: use named parameters as defined in ApiService.recognizeFace()
      final result = await _api.recognizeFace(
        imageBytes: _capturedBytes!,
        fileName: _capturedFileName,
      );
      final emp = context.read<AuthProvider>().currentEmployee;

      if (result.matched) {
        // Verify it's the logged-in employee
        if (emp != null && result.employeeId != emp.employeeId) {
          setState(() {
            _state = AttendanceState.failed;
            _errorMessage = 'Face does not match your registered profile';
          });
          return;
        }

        if (result.attendanceMarked == false) {
          setState(() => _state = AttendanceState.alreadyMarked);
        } else {
          setState(() {
            _state = AttendanceState.success;
            _result = result;
          });
        }
      } else {
        setState(() {
          _state = AttendanceState.failed;
          _errorMessage = result.message ?? 'Face not recognized';
        });
      }
    } catch (e) {
      setState(() {
        _state = AttendanceState.failed;
        _errorMessage = 'Connection error. Please check the server.';
      });
    }
  }

  void _reset() {
    setState(() {
      _capturedBytes = null;
      _capturedFileName = 'photo.jpg';
      _state = AttendanceState.idle;
      _result = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 28),
          _buildCameraSection(),
          const SizedBox(height: 24),
          _buildResultSection(),
          const SizedBox(height: 24),
          _buildActionButtons(),
          const SizedBox(height: 24),
          _buildInstructions(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final emp = context.read<AuthProvider>().currentEmployee;
    return GlassCard(
      borderColor: AppColors.info.withOpacity(0.3),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.info.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.face_outlined, color: AppColors.info, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Face Recognition',
                  style: GoogleFonts.syne(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              if (emp != null)
                Text('Marking attendance for ${emp.name}',
                    style: GoogleFonts.spaceGrotesk(
                        fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(
            TimeOfDay.now().format(context),
            style: GoogleFonts.syne(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.info),
          ),
          Text(
            _formatDate(DateTime.now()),
            style: GoogleFonts.spaceGrotesk(
                fontSize: 10, color: AppColors.textSecondary),
          ),
        ]),
      ]),
    );
  }

  Widget _buildCameraSection() {
    return GestureDetector(
      onTap: _state == AttendanceState.processing
          ? null
          : () => _captureImage(ImageSource.camera),
      child: AnimatedBuilder(
        animation: _pulseAnim,
        builder: (_, child) => Transform.scale(
          scale: _state == AttendanceState.idle && _capturedBytes == null
              ? _pulseAnim.value
              : 1.0,
          child: child,
        ),
        child: Container(
          height: 300,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _getBorderColor(), width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          // FIX: Image.memory instead of Image.file — works on web
          child: _capturedBytes != null
              ? Stack(fit: StackFit.expand, children: [
                  Image.memory(_capturedBytes!, fit: BoxFit.cover),
                  if (_state == AttendanceState.processing) _buildScanOverlay(),
                  if (_state == AttendanceState.success) _buildSuccessOverlay(),
                  if (_state == AttendanceState.failed) _buildFailedOverlay(),
                  if (_state == AttendanceState.alreadyMarked)
                    _buildAlreadyMarkedOverlay(),
                ])
              : _buildCameraPlaceholder(),
        ),
      ),
    );
  }

  Widget _buildCameraPlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.info.withOpacity(0.3), width: 2),
          ),
          child:
              const Icon(Icons.camera_alt_outlined, size: 48, color: AppColors.info),
        ),
        const SizedBox(height: 20),
        Text('Tap to open camera',
            style: GoogleFonts.syne(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
        const SizedBox(height: 6),
        Text('Position your face clearly in the frame',
            style: GoogleFonts.spaceGrotesk(
                fontSize: 12, color: AppColors.textSecondary)),
        const SizedBox(height: 20),
        Container(
          width: 100,
          height: 120,
          decoration: BoxDecoration(
            border:
                Border.all(color: AppColors.info.withOpacity(0.4), width: 1.5),
            borderRadius: BorderRadius.circular(50),
          ),
          child: const Icon(Icons.person_outline,
              size: 60, color: Color(0xFF1A2E4A)),
        ),
      ],
    );
  }

  Widget _buildScanOverlay() {
    return Container(
      color: Colors.black54,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const CircularProgressIndicator(color: AppColors.info, strokeWidth: 3),
        const SizedBox(height: 16),
        Text('Analyzing face...',
            style: GoogleFonts.spaceGrotesk(
                fontSize: 14,
                color: Colors.white,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text('Please wait',
            style: GoogleFonts.spaceGrotesk(fontSize: 11, color: Colors.white60)),
      ]),
    );
  }

  Widget _buildSuccessOverlay() {
    return Container(
      color: AppColors.success.withOpacity(0.75),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.check_circle, size: 64, color: Colors.white),
        const SizedBox(height: 12),
        Text('Attendance Marked!',
            style: GoogleFonts.syne(
                fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
        Text("You're all set for today",
            style: GoogleFonts.spaceGrotesk(fontSize: 12, color: Colors.white70)),
      ]),
    );
  }

  Widget _buildFailedOverlay() {
    return Container(
      color: AppColors.error.withOpacity(0.75),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.cancel_outlined, size: 64, color: Colors.white),
        const SizedBox(height: 12),
        Text('Not Recognized',
            style: GoogleFonts.syne(
                fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(_errorMessage ?? 'Try again with better lighting',
              style:
                  GoogleFonts.spaceGrotesk(fontSize: 12, color: Colors.white70),
              textAlign: TextAlign.center),
        ),
      ]),
    );
  }

  Widget _buildAlreadyMarkedOverlay() {
    return Container(
      color: AppColors.warning.withOpacity(0.8),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.info_outline, size: 64, color: Colors.white),
        const SizedBox(height: 12),
        Text('Already Marked',
            style: GoogleFonts.syne(
                fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
        Text('Your attendance is already recorded today',
            style: GoogleFonts.spaceGrotesk(fontSize: 12, color: Colors.white70),
            textAlign: TextAlign.center),
      ]),
    );
  }

  Widget _buildResultSection() {
    if (_state == AttendanceState.idle && _capturedBytes == null) {
      return const SizedBox.shrink();
    }

    Color color;
    IconData icon;
    String title;
    String subtitle;

    switch (_state) {
      case AttendanceState.success:
        color = AppColors.success;
        icon = Icons.check_circle_outline;
        title = 'Attendance Successfully Marked';
        subtitle = 'Marked at ${TimeOfDay.now().format(context)} today';
        break;
      case AttendanceState.failed:
        color = AppColors.error;
        icon = Icons.error_outline;
        title = 'Recognition Failed';
        subtitle = _errorMessage ?? 'Please try again';
        break;
      case AttendanceState.alreadyMarked:
        color = AppColors.warning;
        icon = Icons.info_outline;
        title = 'Already Marked Today';
        subtitle = 'Your attendance is already recorded for today';
        break;
      case AttendanceState.processing:
        color = AppColors.info;
        icon = Icons.hourglass_top_outlined;
        title = 'Processing...';
        subtitle = 'Comparing face with registered profile';
        break;
      default:
        color = AppColors.info;
        icon = Icons.face_outlined;
        title = 'Photo Captured';
        subtitle = 'Click "Submit" to verify your identity';
    }

    return GlassCard(
      borderColor: color.withOpacity(0.3),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
              Text(subtitle,
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildActionButtons() {
    final hasImage = _capturedBytes != null;
    final isTerminal = _state == AttendanceState.success ||
        _state == AttendanceState.alreadyMarked;
    final isProcessing = _state == AttendanceState.processing;

    if (isTerminal) {
      return PrimaryButton(
        label: 'Mark Again / Reset',
        onPressed: _reset,
        icon: Icons.refresh,
        color: AppColors.surfaceLight,
      );
    }

    return Column(children: [
      if (!hasImage) ...[
        PrimaryButton(
          label: 'Open Camera',
          onPressed: () => _captureImage(ImageSource.camera),
          icon: Icons.camera_alt_outlined,
          color: AppColors.info,
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            onPressed: () => _captureImage(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined,
                color: AppColors.textSecondary, size: 18),
            label: Text('Upload from Gallery',
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF1A2E4A)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ] else ...[
        Row(children: [
          Expanded(
            child: SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: isProcessing ? null : _reset,
                icon: const Icon(Icons.refresh,
                    size: 16, color: AppColors.textSecondary),
                label: Text('Retake',
                    style: GoogleFonts.spaceGrotesk(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF1A2E4A)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: PrimaryButton(
              label: isProcessing ? 'Verifying...' : 'Submit & Verify',
              onPressed: isProcessing ? null : _submitForRecognition,
              isLoading: isProcessing,
              icon: Icons.verified_outlined,
              color: AppColors.info,
            ),
          ),
        ]),
      ],
    ]);
  }

  Widget _buildInstructions() {
    final tips = [
      ('Good Lighting', 'Ensure your face is well-lit from the front',
          Icons.wb_sunny_outlined),
      ('Face Forward', 'Look directly at the camera, avoid angles',
          Icons.face_outlined),
      ('Remove Glasses', 'Remove sunglasses or heavy frames if needed',
          Icons.remove_red_eye_outlined),
      ('Clear Background', 'Plain backgrounds work best for recognition',
          Icons.crop_free_outlined),
    ];

    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Tips for Accurate Recognition',
            style: GoogleFonts.syne(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
        const SizedBox(height: 14),
        ...tips.map((tip) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppColors.info.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(tip.$3, size: 14, color: AppColors.info),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tip.$1,
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary)),
                      Text(tip.$2,
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ]),
            )),
      ]),
    );
  }

  Color _getBorderColor() {
    switch (_state) {
      case AttendanceState.success:
        return AppColors.success;
      case AttendanceState.failed:
        return AppColors.error;
      case AttendanceState.alreadyMarked:
        return AppColors.warning;
      case AttendanceState.processing:
        return AppColors.info;
      default:
        return _capturedBytes != null
            ? AppColors.info.withOpacity(0.5)
            : const Color(0xFF1A2E4A);
    }
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}