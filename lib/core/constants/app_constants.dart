class AppConstants {
  AppConstants._();
  static const String appName    = 'PredictX';
  static const String appTagline = 'AI · AR · Predictive Maintenance';
  static const String appVersion = '1.0.0';
 static const String baseUrl = 'http://10.224.76.125:8000';
  static const Duration apiTimeout = Duration(seconds: 30);
  static const String keyAccessToken  = 'access_token';
  static const String keyRefreshToken = 'refresh_token';
  static const String keyUserId       = 'user_id';
  static const String keyUserRole     = 'user_role';
  static const String keyOnboarded    = 'onboarded';
  static const String roleTechnician  = 'technician';
  static const String roleEngineer    = 'engineer';
  static const String roleManager     = 'manager';
  static const String roleAdmin       = 'admin';
  static const double tempWarning     = 75.0;
  static const double tempCritical    = 90.0;
  static const double vibWarning      = 8.0;
  static const double vibCritical     = 14.0;
  static const double healthWarning   = 60.0;
  static const double healthCritical  = 30.0;
  static const Duration splashDuration = Duration(seconds: 3);
  static const Duration animFast   = Duration(milliseconds: 200);
  static const Duration animNormal = Duration(milliseconds: 350);
  static const Duration animSlow   = Duration(milliseconds: 600);
}

class ApiEndpoints {
  ApiEndpoints._();
  static const String login          = '/v1/auth/login';
  static const String register       = '/v1/auth/register';
  static const String forgotPassword = '/v1/auth/forgot-password';
  static const String refreshToken   = '/v1/auth/refresh';
  static const String profile        = '/v1/auth/profile';
  static const String machines       = '/v1/machines';
  static const String machineById    = '/v1/machines/{id}';
  static const String sensorLive     = '/v1/sensors/{id}/live';
  static const String sensorHistory  = '/v1/sensors/{id}/history';
  static const String predict        = '/v1/predictions/';
  static const String detect         = '/v1/detect/';
  static const String maintenance    = '/v1/maintenance';
  static const String copilotChat    = '/v1/copilot/chat';
  static const String reports        = '/v1/reports/generate';
  static const String notify         = '/v1/notify';
  static const String adminUsers     = '/v1/admin/users';
  static const String auditLogs      = '/v1/admin/audit-logs';
  static const String health         = '/health';
}

class RouteNames {
  RouteNames._();
  static const String splash         = '/';
  static const String login          = '/login';
  static const String register       = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String home           = '/home';
  static const String machines       = '/machines';
  static const String machineDetail  = '/machines/:id';
  static const String sensorMonitor  = '/sensor-monitor/:id';
  static const String prediction     = '/prediction/:id';
  static const String arInspection   = '/ar-inspection/:id';
  static const String defectScan     = '/defect-scan';
  static const String aiCopilot      = '/ai-copilot';
  static const String maintenance    = '/maintenance';
  static const String digitalTwin   = '/digital-twin/:id';
  static const String reports        = '/reports';
  static const String notifications  = '/notifications';
  static const String qrScanner     = '/qr-scanner';
  static const String settings       = '/settings';
  static const String assemblyGuide  = '/assembly-guide';
  static const String profile        = '/profile';
  static const String adminUsers     = '/admin/users';
}
