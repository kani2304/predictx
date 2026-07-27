import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../machines/presentation/providers/machine_provider.dart';
import '../../../machines/domain/entities/machine_entity.dart';
import '../../../machines/presentation/widgets/machine_status_badge.dart';
import '../../../notifications/presentation/screens/notification_center_screen.dart';
import '../../../sensor_monitor/presentation/providers/sensor_provider.dart';
import '../../../maintenance/presentation/providers/maintenance_provider.dart';

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem(this.icon, this.activeIcon, this.label);
}

const _navItems = [
  _NavItem(Icons.dashboard_outlined,               Icons.dashboard_rounded,        'Dashboard'),
  _NavItem(Icons.precision_manufacturing_outlined, Icons.precision_manufacturing,  'Machines'),
  _NavItem(Icons.sensors_outlined,                 Icons.sensors_rounded,          'Sensors'),
  _NavItem(Icons.psychology_outlined,              Icons.psychology_rounded,       'AI Suite'),
  _NavItem(Icons.person_outline_rounded,           Icons.person_rounded,           'Profile'),
];

final currentTabProvider = StateProvider<int>((_) => 0);

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTab = ref.watch(currentTabProvider);
    final user       = ref.watch(currentUserProvider);
    final unread     = ref.watch(unreadCountProvider);
    final pages = [
      const _DashboardPage(),
      const _SensorsHubPage(),
      const _SensorsHubPage(),
      const _AiSuitePage(),
      _ProfilePage(user: user),
    ];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: currentTab, children: pages),
      bottomNavigationBar: _AppBottomNav(
        currentIndex: currentTab,
        unreadCount: unread,
        onTap: (i) {
          if (i == 1) { context.go(RouteNames.machines); return; }
          ref.read(currentTabProvider.notifier).state = i;
        },
      ),
    );
  }
}

// ── Bottom Nav ────────────────────────────────────────────────────────
class _AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final int unreadCount;
  final void Function(int) onTap;
  const _AppBottomNav({required this.currentIndex, required this.onTap, required this.unreadCount});

  @override
  Widget build(BuildContext context) => ClipRect(
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Container(
        height: 68 + MediaQuery.of(context).padding.bottom,
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer.withOpacity(0.95),
          border: const Border(
            top: BorderSide(color: AppColors.outlineVariant, width: 1)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, -4)),
          ],
        ),
        child: Row(
          children: List.generate(_navItems.length, (i) {
            final item = _navItems[i];
            final active = i == currentIndex;
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(clipBehavior: Clip.none, children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 40, height: 32,
                        decoration: active ? BoxDecoration(
                          color: AppColors.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: AppColors.primaryGlow,
                        ) : null,
                        child: Icon(
                          active ? item.activeIcon : item.icon,
                          size: 20,
                          color: active ? AppColors.primaryDim : AppColors.textHint,
                        ),
                      ),
                      if (i == 0 && unreadCount > 0)
                        Positioned(top: -3, right: -3,
                          child: Container(
                            width: 15, height: 15,
                            decoration: BoxDecoration(
                              color: AppColors.critical,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.surfaceContainer, width: 1.5),
                            ),
                            child: Center(child: Text(
                              unreadCount > 9 ? '9+' : '$unreadCount',
                              style: const TextStyle(color: Colors.white, fontSize: 7, fontWeight: FontWeight.w800),
                            )),
                          )),
                    ]),
                    const SizedBox(height: 4),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: AppTextStyles.labelXSmall.copyWith(
                        color: active ? AppColors.primaryDim : AppColors.textHint,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        letterSpacing: 0.5,
                      ),
                      child: Text(item.label),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    ),
  );
}

// ── Dashboard Page ────────────────────────────────────────────────────
class _DashboardPage extends ConsumerWidget {
  const _DashboardPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user          = ref.watch(currentUserProvider);
    final countsAsync   = ref.watch(machineStatusCountsProvider);
    final machinesAsync = ref.watch(machinesStreamProvider);
    final unread        = ref.watch(unreadCountProvider);
    final upcomingAsync = ref.watch(upcomingMaintenanceProvider);
    final now = DateTime.now();

    return CustomScrollView(slivers: [
      // ── Header ────────────────────────────────────────────────────
      SliverAppBar(
        expandedHeight: 130,
        floating: false,
        pinned: true,
        backgroundColor: AppColors.surfaceContainer,
        flexibleSpace: FlexibleSpaceBar(
          background: Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              border: const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
              boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.06), blurRadius: 30, offset: const Offset(0, 4))],
            ),
            padding: const EdgeInsets.fromLTRB(24, 56, 20, 16),
            child: Row(children: [
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_greeting(now.hour).toUpperCase(),
                    style: AppTextStyles.labelSmall.copyWith(color: AppColors.primaryDim, letterSpacing: 2)),
                  const SizedBox(height: 4),
                  Text(user?.displayName ?? 'Engineer', style: AppTextStyles.headlineMedium),
                  const SizedBox(height: 2),
                  Row(children: [
                    PulsingDot(color: AppColors.healthy, size: 6),
                    const SizedBox(width: 6),
                    Text(_roleName(user?.role),
                      style: AppTextStyles.labelSmall.copyWith(color: AppColors.healthy)),
                  ]),
                ],
              )),
              GestureDetector(
                onTap: () => context.push(RouteNames.notifications),
                child: Stack(children: [
                  Container(
                    width: 42, height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.surface.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.outlineVariant),
                    ),
                    child: Icon(
                      unread > 0 ? Icons.notifications_active_rounded : Icons.notifications_outlined,
                      color: unread > 0 ? AppColors.primaryDim : AppColors.textSecondary,
                      size: 22,
                    ),
                  ),
                  if (unread > 0) Positioned(top: 4, right: 4,
                    child: Container(
                      width: 8, height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.critical,
                        boxShadow: AppColors.criticalGlow,
                      ),
                    )),
                ]),
              ),
            ]),
          ),
        ),
      ),

      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        sliver: SliverList(delegate: SliverChildListDelegate([

          // ── Fleet KPIs ────────────────────────────────────────────
          Row(children: [
            const Icon(Icons.router_outlined, size: 12, color: AppColors.primaryDim),
            const SizedBox(width: 6),
            Text('FLEET OVERVIEW', style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.primaryDim, letterSpacing: 2)),
          ]),
          const SizedBox(height: 12),
          countsAsync.when(
            loading: () => _KpiSkeleton(),
            error: (_, __) => const SizedBox.shrink(),
            data: (c) => Row(children: [
              Expanded(child: _KpiCard(label: 'Total',   value: '${c['total']    ?? 0}', icon: Icons.devices_rounded,       color: AppColors.primaryDim)),
              const SizedBox(width: 10),
              Expanded(child: _KpiCard(label: 'Healthy', value: '${c['healthy']  ?? 0}', icon: Icons.check_circle_outline,  color: AppColors.healthy)),
              const SizedBox(width: 10),
              Expanded(child: _KpiCard(label: 'Warn',    value: '${c['warning']  ?? 0}', icon: Icons.warning_amber_rounded, color: AppColors.warning)),
              const SizedBox(width: 10),
              Expanded(child: _KpiCard(label: 'Crit',    value: '${c['critical'] ?? 0}', icon: Icons.error_outline_rounded, color: AppColors.critical)),
            ]),
          ),
          const SizedBox(height: 20),

          // ── Alert Banner ──────────────────────────────────────────
          if (unread > 0) GestureDetector(
            onTap: () => context.push(RouteNames.notifications),
            child: Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.critical.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.critical.withOpacity(0.35)),
              ),
              child: Row(children: [
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.critical.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.notification_important_rounded, color: AppColors.critical, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$unread Active Alert${unread > 1 ? 's' : ''}',
                    style: AppTextStyles.titleSmall.copyWith(color: AppColors.critical)),
                  Text('Tap to review notifications', style: AppTextStyles.bodySmall.copyWith(fontSize: 11)),
                ])),
                const Icon(Icons.chevron_right_rounded, color: AppColors.critical, size: 20),
              ]),
            ),
          ),

          // ── Module Grid ────────────────────────────────────────────
          Row(children: [
            const Icon(Icons.apps_rounded, size: 12, color: AppColors.primaryDim),
            const SizedBox(width: 6),
            Text('QUICK ACCESS', style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.primaryDim, letterSpacing: 2)),
          ]),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2, shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.4,
            children: [
              _ModuleCard(icon: Icons.precision_manufacturing_outlined, title: 'Machine Registry',  color: AppColors.primary,      badge: null,    onTap: () => context.go(RouteNames.machines)),
              _ModuleCard(icon: Icons.sensors_rounded,                  title: 'Sensor Monitor',   color: AppColors.healthy,      badge: 'LIVE',  onTap: () => ref.read(currentTabProvider.notifier).state = 2),
              _ModuleCard(icon: Icons.psychology_rounded,               title: 'AI Prediction',    color: AppColors.secondary,    badge: null,    onTap: () => ref.read(currentTabProvider.notifier).state = 3),
              _ModuleCard(icon: Icons.view_in_ar_rounded,               title: 'AR Inspection',    color: const Color(0xFF8B5CF6),badge: 'AR',    onTap: () => context.push('/ar-inspection')),
              _ModuleCard(icon: Icons.camera_alt_outlined,              title: 'Defect Scan',      color: AppColors.critical,     badge: null,    onTap: () => context.push(RouteNames.defectScan)),
              _ModuleCard(icon: Icons.build_circle_outlined,            title: 'Maintenance',      color: AppColors.warning,      badge: null,    onTap: () => context.push(RouteNames.maintenance)),
              _ModuleCard(icon: Icons.smart_toy_outlined,               title: 'AI Copilot',       color: const Color(0xFF06B6D4),badge: 'NEW',   onTap: () => context.push(RouteNames.aiCopilot)),
              _ModuleCard(icon: Icons.analytics_outlined,               title: 'Digital Twin',     color: AppColors.primaryDim,   badge: null,    onTap: () {}),
              _ModuleCard(icon: Icons.build_outlined,                   title: 'Assembly Guide',   color: const Color(0xFF10B981),badge: 'AI',    onTap: () => context.push(RouteNames.assemblyGuide)),
              _ModuleCard(icon: Icons.picture_as_pdf_outlined,          title: 'Reports',          color: AppColors.onSecondaryContainer.withAlpha(255), badge: null, onTap: () => context.push(RouteNames.reports)),
            ],
          ),
          const SizedBox(height: 24),

          // ── Upcoming Maintenance ───────────────────────────────────
          upcomingAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (upcoming) {
              if (upcoming.isEmpty) return const SizedBox.shrink();
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.build_circle_outlined, size: 12, color: AppColors.warning),
                  const SizedBox(width: 6),
                  Text('UPCOMING MAINTENANCE', style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.warning, letterSpacing: 2)),
                  const SizedBox(width: 10),
                  const Expanded(child: NeonDivider(color: AppColors.outlineVariant)),
                ]),
                const SizedBox(height: 12),
                ...upcoming.take(3).map((log) => GestureDetector(
                  onTap: () => context.push('${RouteNames.maintenance}?machineId=${log.machineId}&machineName=${log.machineName}'),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.outlineVariant),
                    ),
                    child: Row(children: [
                      Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.warning.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.build_circle_outlined, color: AppColors.warning, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(log.machineName, style: AppTextStyles.titleSmall),
                        Text(log.description, style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                          overflow: TextOverflow.ellipsis),
                      ])),
                      Text('${log.scheduledDate.day}/${log.scheduledDate.month}',
                        style: AppTextStyles.labelSmall.copyWith(color: AppColors.warning)),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.textHint, size: 16),
                    ]),
                  ),
                )),
                const SizedBox(height: 4),
              ]);
            },
          ),

          // ── Recent Machines ────────────────────────────────────────
          Row(children: [
            const Icon(Icons.history_rounded, size: 12, color: AppColors.primaryDim),
            const SizedBox(width: 6),
            Text('RECENT MACHINES', style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.primaryDim, letterSpacing: 2)),
            const SizedBox(width: 10),
            const Expanded(child: NeonDivider(color: AppColors.outlineVariant)),
            TextButton(
              onPressed: () => context.go(RouteNames.machines),
              child: Text('View All', style: AppTextStyles.labelSmall.copyWith(color: AppColors.primaryDim)),
            ),
          ]),
          const SizedBox(height: 10),
          machinesAsync.when(
            loading: () => const SizedBox(height: 40, child: Center(
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))),
            error: (_, __) => const SizedBox.shrink(),
            data: (machines) => Column(
              children: machines.take(4).map((m) => _RecentMachineTile(
                machine: m, onTap: () => context.push('${RouteNames.machines}/${m.id}'))).toList(),
            ),
          ),
          const SizedBox(height: 100),
        ])),
      ),
    ]);
  }

  String _greeting(int h) {
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _roleName(String? r) => const {
    'technician': 'Technician', 'engineer': 'Maintenance Engineer',
    'manager': 'Plant Manager', 'admin': 'System Admin',
  }[r] ?? 'User';
}

// ── Sensors Hub ───────────────────────────────────────────────────────
class _SensorsHubPage extends ConsumerWidget {
  const _SensorsHubPage();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final machinesAsync = ref.watch(machinesStreamProvider);
    final mqttSvc       = ref.watch(mqttServiceProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainer,
        elevation: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('SENSOR HUB', style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.primaryDim, letterSpacing: 2)),
          Text('Live Telemetry', style: AppTextStyles.titleLarge),
        ]),
        actions: [
          Padding(padding: const EdgeInsets.only(right: 16),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              PulsingDot(
                color: mqttSvc.isConnected ? AppColors.healthy : AppColors.critical,
                size: 7,
              ),
              const SizedBox(width: 6),
              Text(mqttSvc.isConnected ? 'MQTT LIVE' : 'OFFLINE',
                style: AppTextStyles.labelSmall.copyWith(
                  letterSpacing: 1.5,
                  color: mqttSvc.isConnected ? AppColors.healthy : AppColors.critical)),
            ])),
        ],
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.outlineVariant)),
      ),
      body: machinesAsync.when(
        loading: () => const Center(child: PxLoading()),
        error: (e, _) => Center(child: Text('$e', style: AppTextStyles.bodyMedium)),
        data: (machines) {
          if (machines.isEmpty) return PxEmptyState(
            icon: Icons.sensors_off_rounded,
            title: 'No machines registered',
            message: 'Add a machine to start monitoring sensor data',
          );
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: machines.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _SensorHubCard(machine: machines[i]),
          );
        },
      ),
    );
  }
}

class _SensorHubCard extends ConsumerWidget {
  final MachineEntity machine;
  const _SensorHubCard({required this.machine});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = ref.watch(latestSensorProvider(machine.id)).valueOrNull;
    final statusColor = switch (machine.status) {
      MachineStatus.healthy  => AppColors.healthy,
      MachineStatus.warning  => AppColors.warning,
      MachineStatus.critical => AppColors.critical,
      MachineStatus.offline  => AppColors.textHint,
    };
    return GlassCard(
      onTap: () => context.push('/sensor-monitor/${machine.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(children: [
        Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.sensors_rounded, size: 18, color: statusColor),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(machine.name, style: AppTextStyles.titleMedium, overflow: TextOverflow.ellipsis),
            Text(machine.location, style: AppTextStyles.labelSmall),
          ])),
          MachineStatusBadge(status: machine.status),
        ]),
        if (reading != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _MiniReading(label: 'TEMP', value: '${reading.temperature.toStringAsFixed(1)}°C',
                color: reading.isTempCritical ? AppColors.critical : reading.isTempWarning ? AppColors.warning : AppColors.healthy),
              _MiniReading(label: 'VIB', value: '${reading.vibration.toStringAsFixed(2)}',
                color: reading.isVibCritical ? AppColors.critical : reading.isVibWarning ? AppColors.warning : AppColors.healthy),
              _MiniReading(label: 'RPM', value: reading.rpm.toStringAsFixed(0),
                color: reading.isRpmCritical ? AppColors.critical : reading.isRpmWarning ? AppColors.warning : AppColors.healthy),
              GestureDetector(
                onTap: () => context.push('/digital-twin/${machine.id}'),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                  ),
                  child: const Icon(Icons.analytics_outlined, color: AppColors.primaryDim, size: 16),
                ),
              ),
            ]),
          ),
        ] else ...[
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.hourglass_empty_rounded, size: 14, color: AppColors.textHint),
            const SizedBox(width: 6),
            Text('Waiting for sensor data…', style: AppTextStyles.bodySmall.copyWith(color: AppColors.textHint)),
          ]),
        ],
      ]),
    );
  }
}

class _MiniReading extends StatelessWidget {
  final String label, value;
  final Color color;
  const _MiniReading({required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(label, style: AppTextStyles.labelXSmall),
    const SizedBox(height: 3),
    Text(value, style: AppTextStyles.dataXSmall.copyWith(color: color)),
  ]);
}

// ── AI Suite ──────────────────────────────────────────────────────────
class _AiSuitePage extends ConsumerWidget {
  const _AiSuitePage();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final machinesAsync = ref.watch(machinesStreamProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainer,
        elevation: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('AI SUITE', style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.primaryDim, letterSpacing: 2)),
          Text('Industrial Intelligence', style: AppTextStyles.titleLarge),
        ]),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.outlineVariant)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _AiFeatureCard(
            icon: Icons.psychology_rounded, title: 'Failure Prediction',
            description: 'XGBoost model analyses sensor trends to predict health, remaining useful life and failure probability.',
            color: AppColors.secondary, badge: 'XGBOOST',
            onTap: () {
              final machines = ref.read(machinesStreamProvider).valueOrNull ?? [];
              if (machines.isNotEmpty) context.push('/prediction/${machines.first.id}');
            },
          ),
          const SizedBox(height: 10),
          _AiFeatureCard(
            icon: Icons.camera_enhance_outlined, title: 'Defect Detection',
            description: 'YOLOv8 computer vision scans for cracks, corrosion, leakage, bearing wear and misalignment.',
            color: AppColors.critical, badge: 'YOLOV8',
            onTap: () => context.push(RouteNames.defectScan),
          ),
          const SizedBox(height: 10),
          _AiFeatureCard(
            icon: Icons.smart_toy_outlined, title: 'AI Maintenance Copilot',
            description: 'Groq-powered expert assistant for diagnosis, root cause analysis, and maintenance guidance.',
            color: const Color(0xFF06B6D4), badge: 'GROQ',
            onTap: () => context.push(RouteNames.aiCopilot),
          ),
          const SizedBox(height: 10),
          _AiFeatureCard(
            icon: Icons.analytics_outlined, title: 'Digital Twin',
            description: 'Real-time 3D machine visualisation with live sensor overlay and prediction status.',
            color: AppColors.primaryDim, badge: 'LIVE',
            onTap: () {
              final machines = ref.read(machinesStreamProvider).valueOrNull ?? [];
              if (machines.isNotEmpty) context.push('/digital-twin/${machines.first.id}');
            },
          ),
          const SizedBox(height: 24),
          Row(children: [
            const Icon(Icons.monitor_heart_outlined, size: 12, color: AppColors.primaryDim),
            const SizedBox(width: 6),
            Text('MACHINE HEALTH STATUS', style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.primaryDim, letterSpacing: 2)),
            const SizedBox(width: 10),
            const Expanded(child: NeonDivider()),
          ]),
          const SizedBox(height: 12),
          machinesAsync.when(
            loading: () => const Center(child: PxLoading()),
            error: (_, __) => const SizedBox.shrink(),
            data: (machines) => Column(
              children: machines.take(6).map((m) => _MachinePredictionTile(machine: m)).toList(),
            ),
          ),
          const SizedBox(height: 100),
        ]),
      ),
    );
  }
}

class _AiFeatureCard extends StatelessWidget {
  final IconData icon;
  final String title, description, badge;
  final Color color;
  final VoidCallback onTap;
  const _AiFeatureCard({required this.icon, required this.title, required this.description,
    required this.color, required this.badge, required this.onTap});

  @override
  Widget build(BuildContext context) => GlassCard(
    onTap: onTap,
    padding: const EdgeInsets.all(16),
    child: Row(children: [
      Container(
        width: 52, height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: color.withOpacity(0.10),
          border: Border.all(color: color.withOpacity(0.25)),
          boxShadow: [BoxShadow(color: color.withOpacity(0.15), blurRadius: 12)],
        ),
        child: Icon(icon, color: color, size: 26),
      ),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(title, style: AppTextStyles.titleLarge.copyWith(fontSize: 15)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: color.withOpacity(0.35)),
            ),
            child: Text(badge, style: TextStyle(
              fontSize: 8, color: color, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
          ),
        ]),
        const SizedBox(height: 4),
        Text(description, style: AppTextStyles.bodySmall.copyWith(height: 1.4),
          maxLines: 2, overflow: TextOverflow.ellipsis),
      ])),
      const SizedBox(width: 8),
      Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.7), size: 22),
    ]),
  );
}

class _MachinePredictionTile extends StatelessWidget {
  final MachineEntity machine;
  const _MachinePredictionTile({required this.machine});
  @override
  Widget build(BuildContext context) {
    final color = switch (machine.status) {
      MachineStatus.healthy  => AppColors.healthy,
      MachineStatus.warning  => AppColors.warning,
      MachineStatus.critical => AppColors.critical,
      MachineStatus.offline  => AppColors.textHint,
    };
    return GestureDetector(
      onTap: () => context.push('/prediction/${machine.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Row(children: [
          MachineTypeIcon(type: machine.type, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(machine.name, style: AppTextStyles.titleMedium.copyWith(fontSize: 13),
            overflow: TextOverflow.ellipsis)),
          MachineStatusBadge(status: machine.status, compact: true),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: AppColors.secondary.withOpacity(0.10),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(Icons.psychology_rounded, color: AppColors.secondary, size: 14),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textHint, size: 16),
        ]),
      ),
    );
  }
}

// ── Profile ───────────────────────────────────────────────────────────
class _ProfilePage extends ConsumerWidget {
  final dynamic user;
  const _ProfilePage({this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) => CustomScrollView(slivers: [
    SliverAppBar(
      backgroundColor: AppColors.surfaceContainer,
      expandedHeight: 210,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [AppColors.surfaceContainerLowest, AppColors.surfaceContainer],
            ),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const SizedBox(height: 40),
            Container(
              width: 76, height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.primaryGradient,
                boxShadow: AppColors.primaryGlow,
              ),
              child: Center(child: Text(
                (user?.displayName ?? 'U').substring(0, 1).toUpperCase(),
                style: AppTextStyles.headlineLarge.copyWith(color: AppColors.onPrimary, fontWeight: FontWeight.w800),
              )),
            ),
            const SizedBox(height: 12),
            Text(user?.displayName ?? 'User', style: AppTextStyles.headlineMedium),
            Text(user?.email ?? '', style: AppTextStyles.bodySmall),
          ]),
        ),
      ),
    ),
    SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverList(delegate: SliverChildListDelegate([
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: AppColors.primaryDim.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.badge_outlined, color: AppColors.primaryDim, size: 20),
            ),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ROLE', style: AppTextStyles.labelXSmall),
              Text(const {
                'technician': 'Technician', 'engineer': 'Maintenance Engineer',
                'manager': 'Plant Manager', 'admin': 'System Admin',
              }[user?.role] ?? 'User', style: AppTextStyles.titleMedium.copyWith(color: AppColors.primaryDim)),
            ]),
            if (user?.company != null) ...[
              const Spacer(),
              Text(user!.company, style: AppTextStyles.bodySmall),
            ],
          ]),
        ),
        const SizedBox(height: 16),
        ...[
          ('Edit Profile',     Icons.person_outline_rounded,   () {}),
          ('AI Settings',      Icons.vpn_key_rounded,          () => context.push(RouteNames.settings)),
          ('Notifications',    Icons.notifications_outlined,   () => context.push(RouteNames.notifications)),
          ('Reports',          Icons.picture_as_pdf_outlined,  () => context.push(RouteNames.reports)),
          ('Maintenance Logs', Icons.build_circle_outlined,    () => context.push(RouteNames.maintenance)),
          ('Security',         Icons.security_outlined,        () {}),
          ('Help & Support',   Icons.help_outline_rounded,     () {}),
          ('About PredictX',   Icons.info_outline_rounded,     () {}),
        ].map((item) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            onTap: item.$3,
            tileColor: AppColors.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.outlineVariant),
            ),
            leading: Icon(item.$2, color: AppColors.textSecondary, size: 20),
            title: Text(item.$1, style: AppTextStyles.titleMedium),
            trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textHint, size: 20),
            minLeadingWidth: 20,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          ),
        )),
        const SizedBox(height: 16),
        PxButton(
          label: 'Sign Out',
          outlined: true,
          icon: Icons.logout_rounded,
          onTap: () async {
            await ref.read(authNotifierProvider.notifier).logout();
            if (context.mounted) context.go(RouteNames.login);
          },
        ),
        const SizedBox(height: 40),
      ])),
    ),
  ]);
}

// ── Shared Widgets ────────────────────────────────────────────────────
class _KpiCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _KpiCard({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => GlassCard(
    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
    child: Column(children: [
      Container(
        width: 28, height: 28,
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 16),
      ),
      const SizedBox(height: 4),
      Text(value, style: AppTextStyles.dataSmall.copyWith(color: color)),
      Text(label.toUpperCase(), style: AppTextStyles.labelXSmall),
    ]),
  );
}

class _KpiSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(children: List.generate(4, (i) => Expanded(
    child: Container(
      margin: EdgeInsets.only(left: i > 0 ? 10 : 0), height: 80,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  )));
}

class _ModuleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final String? badge;
  final VoidCallback onTap;
  const _ModuleCard({required this.icon, required this.title, required this.color,
    required this.badge, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.85), color.withOpacity(0.65)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.4)),
        boxShadow: [BoxShadow(color: color.withOpacity(0.20), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Stack(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Colors.white.withOpacity(0.18),
            ),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(height: 4),
          Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: AppTextStyles.titleSmall.copyWith(color: Colors.white, fontSize: 11)),
        ]),
        if (badge != null) Positioned(top: 0, right: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.22),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(badge!, style: const TextStyle(
              fontSize: 8, color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
          )),
      ]),
    ),
  );
}

class _RecentMachineTile extends StatelessWidget {
  final MachineEntity machine;
  final VoidCallback onTap;
  const _RecentMachineTile({required this.machine, required this.onTap});

  Color get _statusColor => switch (machine.status) {
    MachineStatus.healthy  => AppColors.healthy,
    MachineStatus.warning  => AppColors.warning,
    MachineStatus.critical => AppColors.critical,
    MachineStatus.offline  => AppColors.textHint,
  };

  @override
  Widget build(BuildContext context) => GlassCard(
    onTap: onTap,
    padding: const EdgeInsets.all(12),
    child: Row(children: [
      Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: _statusColor.withOpacity(0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: MachineTypeIcon(type: machine.type, size: 20, color: _statusColor),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(machine.name, style: AppTextStyles.titleMedium, overflow: TextOverflow.ellipsis),
        Text(machine.location, style: AppTextStyles.labelSmall),
      ])),
      MachineStatusBadge(status: machine.status, compact: true),
      const SizedBox(width: 6),
      const Icon(Icons.chevron_right_rounded, color: AppColors.textHint, size: 18),
    ]),
  );
}