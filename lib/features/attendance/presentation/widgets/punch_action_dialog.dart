import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/location_service.dart';
import '../controllers/attendance_controller.dart';

class PunchActionDialog extends ConsumerStatefulWidget {
  final bool isClockIn;

  const PunchActionDialog({super.key, required this.isClockIn});

  static Future<void> show(BuildContext context, {required bool isClockIn}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PunchActionDialog(isClockIn: isClockIn),
    );
  }

  @override
  ConsumerState<PunchActionDialog> createState() => _PunchActionDialogState();
}

class _PunchActionDialogState extends ConsumerState<PunchActionDialog> with WidgetsBindingObserver {
  final _noteController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  bool _isLoadingGps = true;
  bool _isSubmitting = false;
  double? _latitude;
  double? _longitude;
  double? _accuracy;

  Uint8List? _selfieBytes;
  String? _selfieBase64;
  bool _isCapturingPhoto = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fetchGps();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _fetchGps();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _fetchGps() async {
    setState(() => _isLoadingGps = true);
    final isGpsReady = await LocationService.isLocationServiceEnabled();
    if (!isGpsReady) {
      if (mounted) {
        setState(() {
          _latitude = null;
          _longitude = null;
          _accuracy = null;
          _isLoadingGps = false;
        });
      }
      return;
    }

    final pos = await LocationService.getCurrentPosition();
    if (mounted) {
      setState(() {
        _latitude = pos?.latitude;
        _longitude = pos?.longitude;
        _accuracy = pos?.accuracy;
        _isLoadingGps = false;
      });
    }
  }

  Future<void> _takeSelfie() async {
    setState(() => _isCapturingPhoto = true);
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 75,
      );

      if (photo != null) {
        final bytes = await photo.readAsBytes();
        if (mounted) {
          setState(() {
            _selfieBytes = bytes;
            _selfieBase64 = base64Encode(bytes);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open camera: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCapturingPhoto = false);
    }
  }

  Future<void> _handlePunch() async {
    if (_latitude == null || _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('GPS Location is required! Please turn on device GPS before clocking in.'),
          backgroundColor: AppColors.error,
        ),
      );
      await LocationService.openLocationSettings();
      _fetchGps();
      return;
    }

    if (_selfieBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please take a live selfie photo before submitting punch.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final notifier = ref.read(attendanceProvider.notifier);
    final note = _noteController.text.trim();

    final success = widget.isClockIn
        ? await notifier.clockIn(
            note: note.isNotEmpty ? note : null,
            selfieBase64: _selfieBase64,
          )
        : await notifier.clockOut(
            note: note.isNotEmpty ? note : null,
            selfieBase64: _selfieBase64,
          );

    if (mounted) {
      setState(() => _isSubmitting = false);
      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                success ? LucideIcons.checkCircle2 : LucideIcons.alertCircle,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  success
                      ? (widget.isClockIn
                          ? 'Clocked in successfully with live selfie!'
                          : 'Clocked out successfully with live selfie!')
                      : 'Failed to record punch. Please try again.',
                ),
              ),
            ],
          ),
          backgroundColor: success ? AppColors.success : AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final title = widget.isClockIn ? 'Mobile Clock In' : 'Mobile Clock Out';
    final actionColor = widget.isClockIn ? AppColors.accent : AppColors.error;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: bottomInset + 24,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle Bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header Row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: actionColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    widget.isClockIn ? LucideIcons.logIn : LucideIcons.logOut,
                    color: actionColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        widget.isClockIn
                            ? 'Capture live selfie photo & GPS to mark present'
                            : 'Capture live selfie photo & GPS to mark punch out',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(LucideIcons.x, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 1. Live Selfie Camera Photo Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _selfieBytes != null ? AppColors.success : AppColors.border,
                  width: _selfieBytes != null ? 1.5 : 1.0,
                ),
              ),
              child: Column(
                children: [
                  if (_selfieBytes == null) ...[
                    // Camera Prompt
                    InkWell(
                      borderRadius: BorderRadius.circular(50),
                      onTap: _isCapturingPhoto ? null : _takeSelfie,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: actionColor.withValues(alpha: 0.15),
                          border: Border.all(color: actionColor, width: 2),
                        ),
                        child: Center(
                          child: _isCapturingPhoto
                              ? CircularProgressIndicator(color: actionColor)
                              : Icon(LucideIcons.camera, color: actionColor, size: 36),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Take Live Selfie Photo',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Front camera photo required to mark attendance as present',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: actionColor,
                        side: BorderSide(color: actionColor),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _isCapturingPhoto ? null : _takeSelfie,
                      icon: const Icon(LucideIcons.camera, size: 16),
                      label: const Text('Open Front Camera'),
                    ),
                  ] else ...[
                    // Photo Preview
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            _selfieBytes!,
                            width: 70,
                            height: 70,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(LucideIcons.checkCircle2, color: AppColors.success, size: 16),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'Selfie Verified',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.success),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Photo attached for manager verification and attendance approval',
                                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _takeSelfie,
                          icon: const Icon(LucideIcons.rotateCcw, size: 14),
                          label: const Text('Retake', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. GPS Location Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _latitude == null && !_isLoadingGps
                    ? AppColors.error.withValues(alpha: 0.12)
                    : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _latitude == null && !_isLoadingGps
                      ? AppColors.error.withValues(alpha: 0.5)
                      : (_latitude != null ? AppColors.success.withValues(alpha: 0.6) : AppColors.border),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _latitude == null && !_isLoadingGps
                          ? AppColors.error.withValues(alpha: 0.2)
                          : (_latitude != null
                              ? AppColors.success.withValues(alpha: 0.15)
                              : AppColors.primary.withValues(alpha: 0.15)),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _latitude == null && !_isLoadingGps ? LucideIcons.mapPinOff : LucideIcons.mapPin,
                      color: _latitude == null && !_isLoadingGps
                          ? AppColors.error
                          : (_latitude != null ? AppColors.success : AppColors.primary),
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _isLoadingGps
                        ? const Row(
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              SizedBox(width: 8),
                              Text('Detecting GPS location...', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            ],
                          )
                        : (_latitude == null
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'GPS Location Turned Off',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.error,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'GPS is mandatory to verify shift attendance',
                                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Text(
                                        'GPS Verified',
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.success),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.success.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '±${_accuracy?.toInt() ?? 10}m accuracy',
                                          style: const TextStyle(fontSize: 10, color: AppColors.success, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_latitude?.toStringAsFixed(6)}, ${_longitude?.toStringAsFixed(6)}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ],
                              )),
                  ),
                  if (_latitude == null && !_isLoadingGps)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () async {
                        await LocationService.openLocationSettings();
                        _fetchGps();
                      },
                      child: const Text('Turn On', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    )
                  else
                    IconButton(
                      icon: const Icon(LucideIcons.refreshCw, size: 16, color: AppColors.textMuted),
                      onPressed: () {
                        setState(() => _isLoadingGps = true);
                        _fetchGps();
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3. Note Input
            const Text(
              'Shift Note (Optional)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _noteController,
              decoration: InputDecoration(
                hintText: widget.isClockIn ? 'e.g. Starting morning shift' : 'e.g. Completed today\'s tasks',
                hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                filled: true,
                fillColor: AppColors.surfaceLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 4. Submit Button
            Builder(
              builder: (context) {
                final isGpsMissing = _latitude == null && !_isLoadingGps;
                final isButtonEnabled = !_isSubmitting && !_isLoadingGps;
                final btnColor = isGpsMissing
                    ? AppColors.error
                    : (_selfieBytes != null ? actionColor : AppColors.surfaceLight);
                final textColor = (isGpsMissing || _selfieBytes != null) ? Colors.white : AppColors.textMuted;

                return ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: btnColor,
                    foregroundColor: textColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: isButtonEnabled
                      ? () {
                          if (isGpsMissing) {
                            LocationService.openLocationSettings().then((_) => _fetchGps());
                          } else {
                            _handlePunch();
                          }
                        }
                      : null,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Icon(
                          isGpsMissing
                              ? LucideIcons.mapPinOff
                              : (_selfieBytes != null
                                  ? (widget.isClockIn ? LucideIcons.logIn : LucideIcons.logOut)
                                  : LucideIcons.camera),
                          size: 18,
                        ),
                  label: Text(
                    _isSubmitting
                        ? 'Submitting Punch...'
                        : (isGpsMissing
                            ? 'Turn On GPS to Submit Punch'
                            : (_selfieBytes == null
                                ? 'Take Selfie Photo First'
                                : (widget.isClockIn ? 'Confirm Clock In (Present)' : 'Confirm Clock Out'))),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
