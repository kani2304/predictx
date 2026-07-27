import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../providers/auth_provider.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  final _formKey   = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  bool _emailSent = false;

  late AnimationController _fadeCtrl;
  late Animation<double>   _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _onSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ref.read(authNotifierProvider.notifier).sendPasswordReset(
      email: _emailCtrl.text.trim(),
      onError: (msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.critical,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      )),
      onSuccess: () => setState(() => _emailSent = true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authNotifierProvider).isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
      ),
      body: Stack(
        children: [
          // Background glow
          Positioned(
            top: -80,
            right: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.accent.withOpacity(0.1),
                  Colors.transparent,
                ]),
              ),
            ),
          ),

          FadeTransition(
            opacity: _fadeAnim,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 20),

                  // Icon
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _emailSent ? AppColors.secondary : AppColors.accent,
                        width: 1.5,
                      ),
                      color: AppColors.surface,
                      boxShadow: [
                        BoxShadow(
                          color: (_emailSent ? AppColors.secondary : AppColors.accent)
                            .withOpacity(0.25),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: Icon(
                      _emailSent
                        ? Icons.mark_email_read_outlined
                        : Icons.lock_reset_rounded,
                      size: 32,
                      color: _emailSent ? AppColors.secondary : AppColors.accent,
                    ),
                  ),

                  const SizedBox(height: 24),

                  Text(
                    _emailSent ? 'Check Your Email' : 'Reset Password',
                    style: AppTextStyles.headlineLarge.copyWith(letterSpacing: 1.5),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _emailSent
                      ? 'We sent a reset link to\n${_emailCtrl.text.trim()}'
                      : 'Enter your registered email address.\nWe\'ll send you a reset link.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMedium.copyWith(height: 1.6),
                  ),

                  const SizedBox(height: 36),

                  if (!_emailSent) ...[
                    GlassCard(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            AppTextField(
                              label: 'Email Address',
                              hint: 'engineer@company.com',
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              prefixIcon: Icons.alternate_email_rounded,
                              validator: Validators.email,
                              autofocus: true,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _onSubmit(),
                            ),
                            const SizedBox(height: 24),
                            CyberButton(
                              label: 'Send Reset Link',
                              isLoading: isLoading,
                              color: AppColors.accent,
                              onTap: isLoading ? null : _onSubmit,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    // Success state
                    GlassCard(
                      borderColor: AppColors.secondary.withOpacity(0.3),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          // Steps
                          _ResetStep(
                            number: '1',
                            text: 'Open the email from PredictX',
                          ),
                          const SizedBox(height: 14),
                          _ResetStep(
                            number: '2',
                            text: 'Click on "Reset Password" link',
                          ),
                          const SizedBox(height: 14),
                          _ResetStep(
                            number: '3',
                            text: 'Create your new password',
                          ),
                          const SizedBox(height: 24),
                          CyberButton(
                            label: 'Back to Sign In',
                            outlined: true,
                            onTap: () => context.go('/login'),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () => setState(() => _emailSent = false),
                            child: Text(
                              'Resend email',
                              style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const Spacer(),

                  // Security note
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.security_outlined,
                          color: AppColors.textSecondary, size: 16),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Reset links expire after 24 hours for your security.',
                            style: AppTextStyles.bodySmall.copyWith(height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResetStep extends StatelessWidget {
  final String number;
  final String text;
  const _ResetStep({required this.number, required this.text});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.secondary.withOpacity(0.15),
          border: Border.all(color: AppColors.secondary, width: 1),
        ),
        child: Center(
          child: Text(number,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.secondary, fontWeight: FontWeight.w700)),
        ),
      ),
      const SizedBox(width: 12),
      Text(text, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary)),
    ],
  );
}
