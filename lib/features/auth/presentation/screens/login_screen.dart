import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../controllers/auth_controller.dart';
import '../../../dashboard/data/providers/dashboard_provider.dart';
import '../../../attendance/presentation/controllers/attendance_controller.dart';
import '../../../tasks/presentation/controllers/tasks_controller.dart';
import '../../../leaves/presentation/controllers/leaves_controller.dart';
import '../../../navigation/presentation/controllers/navigation_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  // FlexIQ Design Tokens (from Figma node 2:2)
  static const Color _canvasBg = Color(0xFFF4F7FA);
  static const Color _navyHero = Color(0xFF142B3E);
  static const Color _brandTeal = Color(0xFF086F73);
  static const Color _brandGold = Color(0xFFF2C76A);
  static const Color _heroEyebrow = Color(0xFFB9C8BF);
  static const Color _heroSubtitle = Color(0xFFC4D0C8);
  static const Color _textSecondary = Color(0xFF526776);
  static const Color _inputBorder = Color(0xFFDCE5EB);
  static const Color _errorRed = Color(0xFFDC2626);

  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final success = await ref.read(authStateProvider.notifier).login(
          _identifierController.text.trim(),
          _passwordController.text,
        );

    if (success && mounted) {
      // Invalidate protected providers so they fetch with the newly obtained token & workspace
      ref.invalidate(navigationProvider);
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(attendanceProvider);
      ref.invalidate(tasksProvider);
      ref.invalidate(leaveBalancesProvider);
      ref.invalidate(myLeaveRequestsProvider);

      context.go('/');
    }
  }

  void _handleForgotPassword() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Reset password',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: _navyHero,
          ),
        ),
        content: Text(
          'Please contact your company HR or workspace administrator to reset your password.',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: _textSecondary,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Got it',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: _brandTeal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _inputBorder, width: 1),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _brandTeal, width: 1.5),
    );
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _errorRed, width: 1),
    );

    return InputDecoration(
      hintText: hintText,
      hintStyle: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: _textSecondary,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      prefixIcon: Padding(
        padding: const EdgeInsets.only(left: 14, right: 10),
        child: Icon(prefixIcon, size: 20, color: _textSecondary),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 46, minHeight: 22),
      suffixIcon: suffixIcon,
      border: border,
      enabledBorder: border,
      focusedBorder: focusedBorder,
      errorBorder: errorBorder,
      focusedErrorBorder: errorBorder,
      errorStyle: GoogleFonts.inter(fontSize: 11, color: _errorRed),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isLoading = authState.status == AuthStatus.loading;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: _navyHero,
      ),
      child: Scaffold(
        backgroundColor: _canvasBg,
        body: CustomScrollView(
          slivers: [
            // 1. Top Navy Welcome Panel
            SliverToBoxAdapter(
              child: _buildWelcomePanel(context),
            ),

            // 2. Main Sign-In Form + Pinned Footer
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                                Text(
                                  'Welcome back',
                                  style: GoogleFonts.inter(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w600,
                                    color: _navyHero,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Sign in with your mobile number or email.',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                    color: _textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // Error Notification Banner
                                if (authState.errorMessage != null) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _errorRed.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _errorRed.withValues(alpha: 0.3),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          LucideIcons.alertCircle,
                                          color: _errorRed,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            authState.errorMessage!,
                                            style: GoogleFonts.inter(
                                              color: _errorRed,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                ],

                                // Identifier Label & Field
                                Text(
                                  'Mobile number or email',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _navyHero,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _identifierController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: _navyHero,
                                  ),
                                  decoration: _buildInputDecoration(
                                    hintText: 'Enter mobile number or email',
                                    prefixIcon: LucideIcons.mail,
                                  ),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'Please enter your mobile number or email';
                                    }
                                    if (val.trim().length < 3) {
                                      return 'Please enter a valid mobile number or email';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 18),

                                // Password Label & Field
                                Text(
                                  'Password',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _navyHero,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) {
                                    if (!isLoading) _submit();
                                  },
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: _navyHero,
                                  ),
                                  decoration: _buildInputDecoration(
                                    hintText: 'Enter your password',
                                    prefixIcon: LucideIcons.lock,
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? LucideIcons.eye
                                            : LucideIcons.eyeOff,
                                        size: 20,
                                        color: _textSecondary,
                                      ),
                                      onPressed: () {
                                        setState(
                                          () => _obscurePassword = !_obscurePassword,
                                        );
                                      },
                                    ),
                                  ),
                                  validator: (val) {
                                    if (val == null || val.isEmpty) {
                                      return 'Please enter your password';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 10),

                                // Forgot Password Link
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: InkWell(
                                    onTap: _handleForgotPassword,
                                    borderRadius: BorderRadius.circular(6),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 4,
                                      ),
                                      child: Text(
                                        'Forgot password?',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _brandTeal,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 22),

                                // Primary Sign In CTA Button
                                SizedBox(
                                  height: 54,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _brandTeal,
                                      disabledBackgroundColor:
                                          _brandTeal.withValues(alpha: 0.65),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    onPressed: isLoading ? null : _submit,
                                    child: isLoading
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                Colors.white,
                                              ),
                                            ),
                                          )
                                        : Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              Center(
                                                child: Text(
                                                  'Sign in',
                                                  style: GoogleFonts.inter(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                              const Positioned(
                                                right: 4,
                                                child: Icon(
                                                  LucideIcons.arrowRight,
                                                  size: 20,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 18),

                                // Zero-Subdomain Helper Text
                                Center(
                                  child: Text(
                                    'No company code needed. We’ll find your workspace.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w400,
                                      color: _textSecondary,
                                    ),
                                  ),
                                ),

                                const Spacer(),
                                const SizedBox(height: 24),

                                // Footer Security Badge
                                SafeArea(
                                  top: false,
                                  child: Center(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          LucideIcons.shieldCheck,
                                          size: 16,
                                          color: _textSecondary,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Your workspace. Securely connected.',
                                          style: GoogleFonts.inter(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: _textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

  Widget _buildWelcomePanel(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      color: _navyHero,
      padding: EdgeInsets.fromLTRB(28, topPadding + 18, 28, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Brand Wordmark + Symbol Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'FlexIQ',
                    style: GoogleFonts.inter(
                      fontSize: 30,
                      fontWeight: FontWeight.w600,
                      color: _brandGold,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'YOUR WORKDAY, CONNECTED',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: _heroEyebrow,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
              const SizedBox(
                width: 56,
                height: 56,
                child: CustomPaint(
                  painter: _FlexIqBrandMarkPainter(_brandGold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 36),

          // Hero Headline
          Text(
            'Less admin.\nMore possibility.',
            style: GoogleFonts.inter(
              fontSize: 34,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              height: 1.22,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 14),

          // Hero Subtitle
          Text(
            'One place for everything you do at work.',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: _heroSubtitle,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom painter for the stylized FlexIQ "F" symbol in warm gold
class _FlexIqBrandMarkPainter extends CustomPainter {
  final Color color;

  const _FlexIqBrandMarkPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.16
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Outer stem + top bar of the "F"
    final stemPath = Path()
      ..moveTo(w * 0.28, h * 0.86)
      ..lineTo(w * 0.28, h * 0.26)
      ..quadraticBezierTo(w * 0.28, h * 0.14, w * 0.42, h * 0.14)
      ..lineTo(w * 0.80, h * 0.14);

    canvas.drawPath(stemPath, paint);

    // Middle horizontal bar with rounded right curve
    final midPath = Path()
      ..moveTo(w * 0.50, h * 0.48)
      ..lineTo(w * 0.72, h * 0.48);

    canvas.drawPath(midPath, paint);
  }

  @override
  bool shouldRepaint(covariant _FlexIqBrandMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}
