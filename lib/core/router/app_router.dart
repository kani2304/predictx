import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/authentication/presentation/providers/auth_provider.dart';
import '../../features/authentication/presentation/screens/login_screen.dart';
import '../../features/authentication/presentation/screens/register_screen.dart';
import '../../features/authentication/presentation/screens/forgot_password_screen.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../../features/dashboard/presentation/screens/home_shell.dart';
import '../../features/machines/presentation/screens/machine_list_screen.dart';
import '../../features/machines/presentation/screens/machine_detail_screen.dart';
import '../../features/machines/presentation/screens/qr_scanner_screen.dart';
import '../../features/sensor_monitor/presentation/screens/sensor_monitor_screen.dart';
import '../../features/notifications/presentation/screens/notification_center_screen.dart';
import '../../features/prediction/presentation/screens/prediction_screen.dart';
import '../../features/defect_detection/presentation/screens/defect_detection_screen.dart';
import '../../features/ai_copilot/presentation/screens/ai_copilot_screen.dart';
import '../../features/maintenance/presentation/screens/maintenance_screen.dart';
import '../../features/digital_twin/presentation/screens/digital_twin_screen.dart';
import '../../features/reports/presentation/screens/reports_screen.dart';
import '../constants/app_constants.dart';
import '../constants/app_colors.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/ar_inspection/presentation/screens/ar_inspection_screen.dart';
import '../../features/ar_inspection/presentation/screens/ar_qr_generator_screen.dart';
import '../../features/assembly_guide/presentation/screens/assembly_guide_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: RouteNames.splash,
    redirect: (context, state) {
      if (authState.isLoading) return null;
      final isAuthenticated = authState.valueOrNull != null;
      final loc = state.matchedLocation;
      final isAuthRoute = loc == RouteNames.login ||
          loc == RouteNames.register ||
          loc == RouteNames.forgotPassword ||
          loc == RouteNames.splash;
      if (!isAuthenticated && !isAuthRoute) return RouteNames.login;
      if (isAuthenticated && isAuthRoute && loc != RouteNames.splash) {
        return RouteNames.home;
      }
      return null;
    },
    routes: [
      // ── Auth ───────────────────────────────────────────────────────
      GoRoute(path: RouteNames.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(
        path: RouteNames.login,
        pageBuilder: (_, s) => CustomTransitionPage(
            key: s.pageKey, child: const LoginScreen(), transitionsBuilder: _fadeSlide),
      ),
      GoRoute(
        path: RouteNames.register,
        pageBuilder: (_, s) => CustomTransitionPage(
            key: s.pageKey, child: const RegisterScreen(), transitionsBuilder: _fadeSlide),
      ),
      GoRoute(
        path: RouteNames.forgotPassword,
        pageBuilder: (_, s) => CustomTransitionPage(
            key: s.pageKey, child: const ForgotPasswordScreen(), transitionsBuilder: _fadeSlide),
      ),

      // ── Shell ──────────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.home,
        pageBuilder: (_, s) => CustomTransitionPage(
            key: s.pageKey, child: const HomeShell(), transitionsBuilder: _fadeSlide),
      ),

      // ── Machines ───────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.machines,
        pageBuilder: (_, s) => CustomTransitionPage(
          key: s.pageKey, child: const MachineListScreen(), transitionsBuilder: _fadeSlide),
        routes: [
          GoRoute(
            path: ':id',
            pageBuilder: (_, s) => CustomTransitionPage(
              key: s.pageKey,
              child: MachineDetailScreen(machineId: s.pathParameters['id']!),
              transitionsBuilder: _fadeSlide,
            ),
          ),
        ],
      ),
      GoRoute(
        path: RouteNames.qrScanner,
        pageBuilder: (_, s) => CustomTransitionPage(
            key: s.pageKey, child: const QrScannerScreen(), transitionsBuilder: _fadeSlide),
      ),

      // ── Sensor Monitor ─────────────────────────────────────────────
      GoRoute(
        path: '/sensor-monitor/:id',
        pageBuilder: (_, s) => CustomTransitionPage(
          key: s.pageKey,
          child: SensorMonitorScreen(machineId: s.pathParameters['id']!),
          transitionsBuilder: _fadeSlide,
        ),
      ),

      // ── Notifications ──────────────────────────────────────────────
      GoRoute(
        path: RouteNames.notifications,
        pageBuilder: (_, s) => CustomTransitionPage(
            key: s.pageKey, child: const NotificationCenterScreen(), transitionsBuilder: _fadeSlide),
      ),

      // ── Prediction ─────────────────────────────────────────────────
      GoRoute(
        path: '/prediction/:id',
        pageBuilder: (_, s) => CustomTransitionPage(
          key: s.pageKey,
          child: PredictionScreen(machineId: s.pathParameters['id']!),
          transitionsBuilder: _fadeSlide,
        ),
      ),

      // ── Defect Detection ───────────────────────────────────────────
      GoRoute(
        path: RouteNames.defectScan,
        pageBuilder: (_, s) => CustomTransitionPage(
          key: s.pageKey,
          child: DefectDetectionScreen(
              machineId: s.uri.queryParameters['machineId']),
          transitionsBuilder: _fadeSlide,
        ),
      ),

      // ── AI Copilot ─────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.aiCopilot,
        pageBuilder: (_, s) => CustomTransitionPage(
          key: s.pageKey,
          child: AiCopilotScreen(
            machineId:   s.uri.queryParameters['machineId'],
            machineName: s.uri.queryParameters['machineName'],
          ),
          transitionsBuilder: _fadeSlide,
        ),
      ),

      // ── Maintenance ────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.maintenance,
        pageBuilder: (_, s) => CustomTransitionPage(
          key: s.pageKey,
          child: MaintenanceScreen(
            machineId:   s.uri.queryParameters['machineId'],
            machineName: s.uri.queryParameters['machineName'],
          ),
          transitionsBuilder: _fadeSlide,
        ),
      ),

      // ── Digital Twin ───────────────────────────────────────────────
      GoRoute(
        path: '/digital-twin/:id',
        pageBuilder: (_, s) => CustomTransitionPage(
          key: s.pageKey,
          child: DigitalTwinScreen(machineId: s.pathParameters['id']!),
          transitionsBuilder: _fadeSlide,
        ),
      ),

      // ── Reports ────────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.reports,
        pageBuilder: (_, s) => CustomTransitionPage(
          key: s.pageKey,
          child: ReportsScreen(machineId: s.uri.queryParameters['machineId']),
          transitionsBuilder: _fadeSlide,
        ),
      ),

      // ── Settings ──────────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.settings,
        pageBuilder: (_, s) => CustomTransitionPage(
            key: s.pageKey, child: const SettingsScreen(), transitionsBuilder: _fadeSlide),
      ),

      // ── AR Inspection ──────────────────────────────────────────────
      GoRoute(
        path: '/ar-inspection/:id',
        pageBuilder: (_, s) => CustomTransitionPage(
          key: s.pageKey,
          child: ArInspectionScreen(machineId: s.pathParameters['id']!),
          transitionsBuilder: _fadeSlide,
        ),
      ),
      GoRoute(
        path: '/ar-inspection',
        pageBuilder: (_, s) => CustomTransitionPage(
          key: s.pageKey,
          child: const ArInspectionScreen(),
          transitionsBuilder: _fadeSlide,
        ),
      ),
      GoRoute(
        path: '/ar-qr-generator',
        pageBuilder: (_, s) => CustomTransitionPage(
          key: s.pageKey,
          child: const ArQrGeneratorScreen(),
          transitionsBuilder: _fadeSlide,
        ),
      ),
      GoRoute(
        path: RouteNames.assemblyGuide,
        pageBuilder: (_, s) => CustomTransitionPage(
          key: s.pageKey,
          child: const AssemblyGuideScreen(),
          transitionsBuilder: _fadeSlide,
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Text('Route not found: ${state.uri}',
            style: const TextStyle(color: Colors.white)),
      ),
    ),
  );
});

Widget _fadeSlide(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) =>
    SlideTransition(
      position: Tween<Offset>(begin: const Offset(0.04, 0), end: Offset.zero)
          .animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
      child: FadeTransition(opacity: animation, child: child),
    );

