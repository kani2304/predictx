import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey    = GlobalKey<FormState>();
  final _emailCtrl  = TextEditingController();
  final _passCtrl   = TextEditingController();
  final _emailFocus = FocusNode();
  final _passFocus  = FocusNode();

  late AnimationController _fadeCtrl;
  late Animation<double>   _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _emailFocus.dispose();
    _passFocus.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _onLogin() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ref.read(authNotifierProvider.notifier).loginWithEmail(
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
      onError: (msg) => _showSnack(msg, isError: true),
      onSuccess: () => context.go(RouteNames.home),
    );
  }

  void _onGoogleLogin() {
    ref.read(authNotifierProvider.notifier).loginWithGoogle(
      onError: (msg) => _showSnack(msg, isError: true),
      onSuccess: () => context.go(RouteNames.home),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(isError ? Icons.error_outline : Icons.check_circle_outline,
          color: isError ? AppColors.critical : AppColors.secondary, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(msg, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary))),
      ]),
      backgroundColor: AppColors.surfaceVariant,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authNotifierProvider).isLoading;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // ── Background decorations ──────────────────────────────
          Positioned(
            top: -80,
            right: -80,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.primary.withOpacity(0.15),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
          Positioned(
            bottom: -60,
            left: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.secondary.withOpacity(0.10),
                  Colors.transparent,
                ]),
              ),
            ),
          ),

          // ── Grid overlay ───────────────────────────────────────
          CustomPaint(
            painter: _SubtleGridPainter(),
            size: size,
          ),

          // ── Content ────────────────────────────────────────────
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    SizedBox(height: size.height * 0.08),

                    // Logo + brand
                    _buildHeader(),

                    const SizedBox(height: 40),

                    // Form card
                    GlassCard(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('WELCOME BACK',
                              style: AppTextStyles.headlineLarge.copyWith(letterSpacing: 3)),
                            const SizedBox(height: 4),
                            Text('Access your maintenance dashboard',
                              style: AppTextStyles.bodyMedium),
                            const SizedBox(height: 28),

                            AppTextField(
                              label: 'Email',
                              hint: 'engineer@company.com',
                              controller: _emailCtrl,
                              focusNode: _emailFocus,
                              keyboardType: TextInputType.emailAddress,
                              prefixIcon: Icons.alternate_email_rounded,
                              validator: Validators.email,
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) =>
                                FocusScope.of(context).requestFocus(_passFocus),
                            ),

                            const SizedBox(height: 20),

                            AppTextField(
                              label: 'Password',
                              hint: '••••••••',
                              controller: _passCtrl,
                              focusNode: _passFocus,
                              isPassword: true,
                              prefixIcon: Icons.lock_outline_rounded,
                              validator: (v) => v == null || v.isEmpty ? 'Password is required' : null,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _onLogin(),
                            ),

                            const SizedBox(height: 12),

                            // Forgot password
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => context.push(RouteNames.forgotPassword),
                                child: Text('Forgot Password?',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.primary)),
                              ),
                            ),

                            const SizedBox(height: 8),

                            CyberButton(
                              label: 'Sign In',
                              loading: isLoading,
                              onTap: isLoading ? null : _onLogin,
                            ),

                            const SizedBox(height: 20),

                            // Divider
                            Row(children: [
                              const Expanded(child: Divider(color: AppColors.outlineVariant)),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Text('OR', style: AppTextStyles.bodySmall),
                              ),
                              const Expanded(child: Divider(color: AppColors.outlineVariant)),
                            ]),

                            const SizedBox(height: 20),

                            // Google button
                            CyberButton(
                              label: 'Continue with Google',
                              outlined: true,
                              icon: Icons.g_mobiledata_rounded,
                              loading: false,
                              onTap: isLoading ? null : _onGoogleLogin,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Register link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("Don't have an account?",
                          style: AppTextStyles.bodyMedium),
                        TextButton(
                          onPressed: () => context.push(RouteNames.register),
                          child: Text('Register',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            )),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() => Column(
    children: [
      // Animated logo
      Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 1.5),
          color: AppColors.surfaceContainerLowest,
          boxShadow: [
            BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 20),
          ],
        ),
        child: const Icon(Icons.precision_manufacturing_outlined,
          size: 34, color: AppColors.primary),
      ),
      const SizedBox(height: 16),
      Text(AppConstants.appName,
        style: AppTextStyles.displayMedium.copyWith(
          letterSpacing: 4,
          shadows: [Shadow(color: AppColors.primary.withOpacity(0.5), blurRadius: 12)],
        )),
      const SizedBox(height: 4),
      Text(AppConstants.appTagline,
        style: AppTextStyles.bodySmall.copyWith(letterSpacing: 2.5)),
    ],
  );
}

class _SubtleGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = AppColors.primary.withOpacity(0.025)..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 48) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y < size.height; y += 48) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }
  @override bool shouldRepaint(_) => false;
}
