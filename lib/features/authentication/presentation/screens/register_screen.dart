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

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey     = GlobalKey<FormState>();
  final _nameCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();

  String _selectedRole = 'technician';
  bool _agreedToTerms  = false;

  late AnimationController _fadeCtrl;
  late Animation<double>   _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose(); _companyCtrl.dispose();
    _phoneCtrl.dispose(); _passCtrl.dispose(); _confirmCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _onRegister() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_agreedToTerms) {
      _showSnack('Please accept the terms and conditions', isError: true);
      return;
    }
    ref.read(authNotifierProvider.notifier).register(
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
      displayName: _nameCtrl.text.trim(),
      role: _selectedRole,
      company: _companyCtrl.text.trim().isEmpty ? null : _companyCtrl.text.trim(),
      phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
      onError: (msg) => _showSnack(msg, isError: true),
      onSuccess: () {
        _showSnack('Account created! Please check your email to verify.');
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) context.go(RouteNames.login);
        });
      },
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(isError ? Icons.error_outline : Icons.check_circle_outline,
          color: isError ? AppColors.critical : AppColors.secondary, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(msg,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary))),
      ]),
      backgroundColor: AppColors.surfaceVariant,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 4),
    ));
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
        title: Text('CREATE ACCOUNT',
          style: AppTextStyles.titleLarge.copyWith(letterSpacing: 2)),
      ),
      body: Stack(
        children: [
          // Background glow
          Positioned(
            top: -100,
            left: -60,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.secondary.withOpacity(0.08),
                  Colors.transparent,
                ]),
              ),
            ),
          ),

          FadeTransition(
            opacity: _fadeAnim,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Step indicator
                    _buildStepIndicator(),
                    const SizedBox(height: 24),

                    // Personal Info Section
                    _sectionHeader('01', 'Personal Information'),
                    const SizedBox(height: 16),

                    GlassCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          AppTextField(
                            label: 'Full Name',
                            hint: 'John Engineer',
                            controller: _nameCtrl,
                            prefixIcon: Icons.person_outline_rounded,
                            validator: Validators.name,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'Email Address',
                            hint: 'john@factory.com',
                            controller: _emailCtrl,
                            prefixIcon: Icons.alternate_email_rounded,
                            keyboardType: TextInputType.emailAddress,
                            validator: Validators.email,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'Company (Optional)',
                            hint: 'ACME Manufacturing Ltd.',
                            controller: _companyCtrl,
                            prefixIcon: Icons.business_outlined,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'Phone (Optional)',
                            hint: '+91 98765 43210',
                            controller: _phoneCtrl,
                            prefixIcon: Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            validator: Validators.phone,
                            textInputAction: TextInputAction.next,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Role Section
                    _sectionHeader('02', 'Select Your Role'),
                    const SizedBox(height: 16),

                    _buildRoleSelector(),

                    const SizedBox(height: 20),

                    // Security Section
                    _sectionHeader('03', 'Set Password'),
                    const SizedBox(height: 16),

                    GlassCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          AppTextField(
                            label: 'Password',
                            hint: 'Min. 8 chars, 1 uppercase, 1 number',
                            controller: _passCtrl,
                            isPassword: true,
                            prefixIcon: Icons.lock_outline_rounded,
                            validator: Validators.password,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'Confirm Password',
                            hint: 'Re-enter password',
                            controller: _confirmCtrl,
                            isPassword: true,
                            prefixIcon: Icons.lock_outline_rounded,
                            validator: (v) =>
                              Validators.confirmPassword(v, _passCtrl.text),
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _onRegister(),
                          ),

                          const SizedBox(height: 16),

                          // Password strength
                          _PasswordStrengthBar(password: _passCtrl.text),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Terms
                    GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _agreedToTerms,
                            onChanged: (v) => setState(() => _agreedToTerms = v ?? false),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                style: AppTextStyles.bodySmall,
                                children: [
                                  const TextSpan(text: 'I agree to the '),
                                  TextSpan(
                                    text: 'Terms of Service',
                                    style: TextStyle(color: AppColors.primary),
                                  ),
                                  const TextSpan(text: ' and '),
                                  TextSpan(
                                    text: 'Privacy Policy',
                                    style: TextStyle(color: AppColors.primary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    CyberButton(
                      label: 'Create Account',
                      loading: isLoading,
                      onTap: isLoading ? null : _onRegister,
                    ),

                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Already have an account?', style: AppTextStyles.bodyMedium),
                        TextButton(
                          onPressed: () => context.go(RouteNames.login),
                          child: Text('Sign In',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.primary, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() => Row(
    children: [
      for (int i = 0; i < 3; i++) ...[
        Expanded(
          child: Container(
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.3 + i * 0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        if (i < 2) const SizedBox(width: 4),
      ],
    ],
  );

  Widget _sectionHeader(String number, String title) => Row(
    children: [
      Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 1.5),
        ),
        child: Center(
          child: Text(number,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700)),
        ),
      ),
      const SizedBox(width: 10),
      Text(title, style: AppTextStyles.titleMedium.copyWith(letterSpacing: 0.8)),
      const SizedBox(width: 10),
      const Expanded(child: NeonDivider()),
    ],
  );

  Widget _buildRoleSelector() => Column(
    children: [
      _RoleTile(
        icon: Icons.handyman_outlined,
        title: 'Technician',
        subtitle: 'Scan machines, view AR overlays, receive alerts',
        value: 'technician',
        groupValue: _selectedRole,
        onChanged: (v) => setState(() => _selectedRole = v!),
      ),
      const SizedBox(height: 10),
      _RoleTile(
        icon: Icons.engineering_outlined,
        title: 'Maintenance Engineer',
        subtitle: 'Analyze conditions, view predictions, generate reports',
        value: 'engineer',
        groupValue: _selectedRole,
        onChanged: (v) => setState(() => _selectedRole = v!),
      ),
      const SizedBox(height: 10),
      _RoleTile(
        icon: Icons.manage_accounts_outlined,
        title: 'Plant Manager',
        subtitle: 'Monitor all machines, view analytics dashboard',
        value: 'manager',
        groupValue: _selectedRole,
        onChanged: (v) => setState(() => _selectedRole = v!),
      ),
    ],
  );
}

class _RoleTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String value;
  final String groupValue;
  final void Function(String?) onChanged;

  const _RoleTile({
    required this.icon, required this.title, required this.subtitle,
    required this.value, required this.groupValue, required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withOpacity(0.08) : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected ? [
            BoxShadow(color: AppColors.primary.withOpacity(0.15), blurRadius: 12),
          ] : null,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                  ? AppColors.primary.withOpacity(0.15)
                  : AppColors.surface,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.outlineVariant),
              ),
              child: Icon(icon,
                color: selected ? AppColors.primary : AppColors.textSecondary, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: selected ? AppColors.primary : AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppTextStyles.bodySmall),
                ],
              ),
            ),
            Radio<String>(
              value: value,
              groupValue: groupValue,
              onChanged: onChanged,
              activeColor: AppColors.primary,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
      ),
    );
  }
}

class _PasswordStrengthBar extends StatelessWidget {
  final String password;
  const _PasswordStrengthBar({required this.password});

  int _score() {
    int s = 0;
    if (password.length >= 8) s++;
    if (password.contains(RegExp(r'[A-Z]'))) s++;
    if (password.contains(RegExp(r'[0-9]'))) s++;
    if (password.contains(RegExp(r'[!@#\$%^&*]'))) s++;
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final score = password.isEmpty ? 0 : _score();
    final labels  = ['', 'Weak', 'Fair', 'Good', 'Strong'];
    final colors  = [
      Colors.transparent,
      AppColors.critical,
      AppColors.warning,
      AppColors.warning,
      AppColors.secondary,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(4, (i) => Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 3,
              margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
              decoration: BoxDecoration(
                color: i < score ? colors[score] : AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          )),
        ),
        if (password.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Password strength: ${labels[score]}',
            style: AppTextStyles.bodySmall.copyWith(color: colors[score]),
          ),
        ],
      ],
    );
  }
}
