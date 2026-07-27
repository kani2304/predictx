import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoCtrl;
  late AnimationController _radarCtrl;
  late AnimationController _textCtrl;
  late AnimationController _progressCtrl;

  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _textOpacity;
  late Animation<double> _progressValue;

  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _startSequence();
  }

  void _setupAnimations() {
    _radarCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoScale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.0, 0.6)),
    );

    _textCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut),
    );

    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _progressValue = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _progressCtrl, curve: Curves.easeInOut),
    );
  }

  Future<void> _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    _logoCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    _textCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    _progressCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 2200));
    if (!mounted) return;
    _navigate();
  }

  void _navigate() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    final authState = ref.read(authStateProvider);
    authState.when(
      data: (user) => context.go(user != null ? RouteNames.home : RouteNames.login),
      loading: () => context.go(RouteNames.login),
      error: (_, __) => context.go(RouteNames.login),
    );
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    _radarCtrl.dispose();
    _textCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: Stack(
      children: [
        // Radar ring background
        Center(
          child: AnimatedBuilder(
            animation: _radarCtrl,
            builder: (_, __) => CustomPaint(
              painter: _RadarPainter(_radarCtrl.value),
              size: const Size(320, 320),
            ),
          ),
        ),

        // Grid lines
        CustomPaint(
          painter: _GridPainter(),
          size: MediaQuery.of(context).size,
        ),

        // Main content
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo
              AnimatedBuilder(
                animation: _logoCtrl,
                builder: (_, __) => Opacity(
                  opacity: _logoOpacity.value,
                  child: Transform.scale(
                    scale: _logoScale.value,
                    child: _buildLogo(),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // App name
              FadeTransition(
                opacity: _textOpacity,
                child: Column(
                  children: [
                    Text(
                      AppConstants.appName,
                      style: AppTextStyles.displayLarge.copyWith(
                        fontSize: 42,
                        letterSpacing: 6,
                        color: AppColors.textPrimary,
                        shadows: [
                          Shadow(
                            color: AppColors.primary.withOpacity(0.6),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppConstants.appTagline,
                      style: AppTextStyles.bodySmall.copyWith(
                        letterSpacing: 3,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 60),

              // Progress bar
              FadeTransition(
                opacity: _textOpacity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 60),
                  child: Column(
                    children: [
                      AnimatedBuilder(
                        animation: _progressValue,
                        builder: (_, __) => _ProgressBar(value: _progressValue.value),
                      ),
                      const SizedBox(height: 12),
                      AnimatedBuilder(
                        animation: _progressValue,
                        builder: (_, __) => Text(
                          _loadingLabel(_progressValue.value),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Version
        Positioned(
          bottom: 32,
          left: 0,
          right: 0,
          child: Text(
            'v${AppConstants.appVersion}',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textHint),
          ),
        ),
      ],
    ),
  );

  Widget _buildLogo() => Container(
    width: 88,
    height: 88,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.primary, width: 2),
      color: AppColors.surface,
      boxShadow: [
        BoxShadow(color: AppColors.primary.withOpacity(0.4), blurRadius: 24, spreadRadius: 2),
      ],
    ),
    child: Center(
      child: Icon(Icons.precision_manufacturing_outlined,
        size: 42,
        color: AppColors.primary,
        shadows: [Shadow(color: AppColors.primary.withOpacity(0.8), blurRadius: 12)],
      ),
    ),
  );

  String _loadingLabel(double v) {
    if (v < 0.3) return 'INITIALIZING SYSTEMS...';
    if (v < 0.6) return 'LOADING AI MODELS...';
    if (v < 0.9) return 'CONNECTING TO SENSORS...';
    return 'READY';
  }
}

class _ProgressBar extends StatelessWidget {
  final double value;
  const _ProgressBar({required this.value});

  @override
  Widget build(BuildContext context) => Container(
    height: 2,
    decoration: BoxDecoration(
      color: AppColors.outlineVariant,
      borderRadius: BorderRadius.circular(1),
    ),
    child: FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: value.clamp(0.0, 1.0),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.secondary],
          ),
          borderRadius: BorderRadius.circular(1),
          boxShadow: [
            BoxShadow(color: AppColors.primary.withOpacity(0.6), blurRadius: 6),
          ],
        ),
      ),
    ),
  );
}

class _RadarPainter extends CustomPainter {
  final double progress;
  _RadarPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ringPaint = Paint()
      ..color = AppColors.primary.withOpacity(0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final r in [40.0, 80.0, 120.0, 160.0]) {
      canvas.drawCircle(center, r, ringPaint);
    }

    // Sweep
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [Colors.transparent, AppColors.primary.withOpacity(0.3), Colors.transparent],
        stops: const [0.0, 0.15, 0.3],
        transform: GradientRotation(progress * math.pi * 2),
      ).createShader(Rect.fromCircle(center: center, radius: 160))
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, 160, sweepPaint);
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.progress != progress;
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary.withOpacity(0.03)
      ..strokeWidth = 1;
    const spacing = 40.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
