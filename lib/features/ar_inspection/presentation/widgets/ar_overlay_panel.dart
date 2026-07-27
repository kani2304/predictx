import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../machines/domain/entities/machine_entity.dart';
import '../../../machines/presentation/widgets/machine_status_badge.dart';
import '../../../sensor_monitor/domain/entities/sensor_reading.dart';
import '../../domain/entities/ar_scan_result.dart';
import '../providers/ar_provider.dart';

// ── Main AR overlay panel ─────────────────────────────────────────────
class ArOverlayPanel extends ConsumerWidget {
  final ArScanResult scanResult;

  const ArOverlayPanel({super.key, required this.scanResult});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode      = ref.watch(arOverlayModeProvider);
    final liveAsync = ref.watch(arLiveSensorProvider(scanResult.machineId));
    final reading   = liveAsync.valueOrNull ?? scanResult.latestReading;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MachineCard(machine: scanResult.machine, reading: reading),
          const SizedBox(height: 12),
          _ModeTabs(mode: mode),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: switch (mode) {
              ArOverlayMode.sensors    => _SensorsView(reading: reading),
              ArOverlayMode.health     => _HealthView(reading: reading, machine: scanResult.machine),
              ArOverlayMode.maintenance => _MaintenanceView(machine: scanResult.machine),
              ArOverlayMode.alerts     => _AlertsView(reading: reading),
            },
          ),
        ],
      ),
    );

  }
}

// ── Machine identity card ─────────────────────────────────────────────
class _MachineCard extends StatelessWidget {
  final MachineEntity    machine;
  final SensorReading?   reading;
  const _MachineCard({required this.machine, this.reading});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withOpacity(0.15),
              blurRadius: 20, spreadRadius: 2),
        ],
      ),
      child: Row(
        children: [
          // Machine icon
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withOpacity(0.15),
              border: Border.all(color: AppColors.primary.withOpacity(0.5)),
            ),
            child: Center(
              child: Text(machine.type.icon,
                  style: const TextStyle(fontSize: 22)),
            ),
          ),
          const SizedBox(width: 12),

          // Machine info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(machine.name,
                    style: AppTextStyles.titleMedium.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(machine.type.displayName,
                    style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primary)),
                Text('📍 ${machine.location}',
                    style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary, fontSize: 11)),
              ],
            ),
          ),

          // Status badge
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              MachineStatusBadge(status: machine.status),
              if (reading != null) ...[
                const SizedBox(height: 4),
                Row(children: [
                  PulsingDot(
                    color: AppColors.secondary,
                    size: 6,
                  ),
                  const SizedBox(width: 4),
                  Text('LIVE',
                      style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.secondary,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2)),
                ]),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ── Mode selector tabs ────────────────────────────────────────────────
class _ModeTabs extends ConsumerWidget {
  final ArOverlayMode mode;
  const _ModeTabs({required this.mode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabs = [
      (ArOverlayMode.sensors,     '📡', 'Sensors'),
      (ArOverlayMode.health,      '❤️', 'Health'),
      (ArOverlayMode.maintenance, '🔧', 'Maint.'),
      (ArOverlayMode.alerts,      '⚠️', 'Alerts'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.88),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: tabs.map((tab) {
          final (tabMode, icon, label) = tab;
          final selected = mode == tabMode;
          return Expanded(
            child: GestureDetector(
              onTap: () => ref.read(arOverlayModeProvider.notifier).state = tabMode,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withOpacity(0.2)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: selected
                      ? Border.all(color: AppColors.primary.withOpacity(0.5))
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(icon, style: const TextStyle(fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(label,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: selected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: selected
                              ? FontWeight.w700 : FontWeight.normal,
                        )),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Sensors view ──────────────────────────────────────────────────────
class _SensorsView extends StatelessWidget {
  final SensorReading? reading;
  const _SensorsView({this.reading});

  @override
  Widget build(BuildContext context) {
    if (reading == null) {
      return _NoDataCard(message: 'No sensor data available.\nConnect MQTT or add data manually.');
    }

    return Column(
      children: [
        Row(children: [
          Expanded(child: _SensorTile(
            label: 'TEMPERATURE',
            value: '${reading!.temperature.toStringAsFixed(1)}°C',
            icon: '🌡️',
            isWarning: reading!.isTempWarning,
            isCritical: reading!.isTempCritical,
            progress: reading!.temperature / 100,
          )),
          const SizedBox(width: 8),
          Expanded(child: _SensorTile(
            label: 'VIBRATION',
            value: '${reading!.vibration.toStringAsFixed(2)} mm/s',
            icon: '〰️',
            isWarning: reading!.isVibWarning,
            isCritical: reading!.isVibCritical,
            progress: reading!.vibration / 20,
          )),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _SensorTile(
            label: 'RPM',
            value: '${reading!.rpm.toStringAsFixed(0)} RPM',
            icon: '⚙️',
            isWarning: reading!.isRpmWarning,
            isCritical: reading!.isRpmCritical,
            progress: reading!.rpm / 4000,
          )),
          const SizedBox(width: 8),
          Expanded(child: _SensorTile(
            label: 'OP. HOURS',
            value: '${reading!.operatingHours.toStringAsFixed(0)} hrs',
            icon: '⏱️',
            isWarning: false,
            isCritical: false,
            progress: (reading!.operatingHours % 1000) / 1000,
          )),
        ]),
      ],
    );
  }
}

class _SensorTile extends StatelessWidget {
  final String label, value, icon;
  final bool isWarning, isCritical;
  final double progress;

  const _SensorTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.isWarning,
    required this.isCritical,
    required this.progress,
  });

  Color get _color {
    if (isCritical) return AppColors.critical;
    if (isWarning)  return AppColors.warning;
    return AppColors.secondary;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.88),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _color.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(color: _color.withOpacity(0.1),
              blurRadius: 8, spreadRadius: 1),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(icon, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 9,
                      letterSpacing: 0.8),
                  overflow: TextOverflow.ellipsis),
            ),
          ]),
          const SizedBox(height: 6),
          Text(value,
              style: AppTextStyles.titleMedium.copyWith(
                  color: _color, fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              backgroundColor: AppColors.cardBorder,
              valueColor: AlwaysStoppedAnimation<Color>(_color),
              minHeight: 3,
            ),
          ),
          if (isCritical)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('⚠ CRITICAL',
                  style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.critical,
                      fontSize: 9,
                      fontWeight: FontWeight.w700)),
            )
          else if (isWarning)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('△ WARNING',
                  style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.warning,
                      fontSize: 9,
                      fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}

// ── Health view ───────────────────────────────────────────────────────
class _HealthView extends StatelessWidget {
  final SensorReading?   reading;
  final MachineEntity    machine;
  const _HealthView({this.reading, required this.machine});

  double get _healthScore {
    if (reading == null) return 100;
    double score = 100;
    if (reading!.isTempCritical)   score -= 35;
    else if (reading!.isTempWarning) score -= 15;
    if (reading!.isVibCritical)    score -= 35;
    else if (reading!.isVibWarning)  score -= 15;
    if (reading!.isRpmCritical)    score -= 30;
    else if (reading!.isRpmWarning)  score -= 10;
    return score.clamp(0, 100);
  }

  Color get _healthColor {
    if (_healthScore < 30) return AppColors.critical;
    if (_healthScore < 60) return AppColors.warning;
    return AppColors.secondary;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _healthColor.withOpacity(0.4)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Health score ring
          SizedBox(
            width: 120, height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: _healthScore / 100,
                  strokeWidth: 10,
                  backgroundColor: AppColors.cardBorder,
                  valueColor: AlwaysStoppedAnimation<Color>(_healthColor),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${_healthScore.toInt()}%',
                        style: TextStyle(
                            color: _healthColor,
                            fontSize: 26,
                            fontWeight: FontWeight.w800)),
                    Text('HEALTH',
                        style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 10,
                            letterSpacing: 1.5)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Status label
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: _healthColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _healthColor.withOpacity(0.5)),
            ),
            child: Text(
              _healthScore >= 70
                  ? '✅ OPERATING NORMALLY'
                  : _healthScore >= 40
                  ? '⚠️ ATTENTION REQUIRED'
                  : '🚨 IMMEDIATE ACTION NEEDED',
              style: AppTextStyles.bodySmall.copyWith(
                  color: _healthColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 11),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            reading == null
                ? 'No sensor data. Health estimated from machine status.'
                : 'Based on live sensor readings',
            style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Maintenance view ──────────────────────────────────────────────────
class _MaintenanceView extends StatelessWidget {
  final MachineEntity machine;
  const _MaintenanceView({required this.machine});

  @override
  Widget build(BuildContext context) {
    final daysSinceMaint = machine.lastMaintenanceDate == null
        ? null
        : DateTime.now().difference(machine.lastMaintenanceDate!).inDays;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🔧 MAINTENANCE INFO',
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2)),
          const SizedBox(height: 12),
          _InfoRow('Machine ID', machine.id.substring(0, 8).toUpperCase()),
          _InfoRow('Type', machine.type.displayName),
          _InfoRow('Location', machine.location),
          _InfoRow('Installed',
              _formatDate(machine.installationDate)),
          _InfoRow('Last Maintenance',
              machine.lastMaintenanceDate != null
                  ? '${_formatDate(machine.lastMaintenanceDate!)} ($daysSinceMaint days ago)'
                  : 'No record'),
          const SizedBox(height: 12),
          if (daysSinceMaint != null && daysSinceMaint > 90)
            _AlertBanner(
              color: AppColors.warning,
              message: 'Maintenance overdue by ${daysSinceMaint - 90} days',
            ),
          if (machine.status == MachineStatus.critical)
            _AlertBanner(
              color: AppColors.critical,
              message: 'Machine in critical state — stop operation',
            ),
        ],
      ),
    );
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(label,
                style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary, fontSize: 11)),
          ),
          Expanded(
            flex: 3,
            child: Text(value,
                style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 11),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  final Color color;
  final String message;
  const _AlertBanner({required this.color, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(message,
          style: AppTextStyles.bodySmall.copyWith(
              color: color, fontWeight: FontWeight.w600, fontSize: 11)),
    );
  }
}

// ── Alerts view ───────────────────────────────────────────────────────
class _AlertsView extends StatelessWidget {
  final SensorReading? reading;
  const _AlertsView({this.reading});

  @override
  Widget build(BuildContext context) {
    if (reading == null) {
      return _NoDataCard(message: 'No sensor data.\nCannot evaluate alerts.');
    }

    final alerts = <(String, String, Color)>[];

    if (reading!.isTempCritical)
      alerts.add(('🔴 CRITICAL', 'Temperature ${reading!.temperature.toStringAsFixed(1)}°C exceeds 90°C limit', AppColors.critical));
    else if (reading!.isTempWarning)
      alerts.add(('🟡 WARNING', 'Temperature ${reading!.temperature.toStringAsFixed(1)}°C exceeds 75°C warning', AppColors.warning));

    if (reading!.isVibCritical)
      alerts.add(('🔴 CRITICAL', 'Vibration ${reading!.vibration.toStringAsFixed(2)} mm/s exceeds 14 mm/s limit', AppColors.critical));
    else if (reading!.isVibWarning)
      alerts.add(('🟡 WARNING', 'Vibration ${reading!.vibration.toStringAsFixed(2)} mm/s exceeds 8 mm/s warning', AppColors.warning));

    if (reading!.isRpmCritical)
      alerts.add(('🔴 CRITICAL', 'RPM ${reading!.rpm.toStringAsFixed(0)} exceeds 3800 RPM limit', AppColors.critical));
    else if (reading!.isRpmWarning)
      alerts.add(('🟡 WARNING', 'RPM ${reading!.rpm.toStringAsFixed(0)} exceeds 3200 RPM warning', AppColors.warning));

    if (alerts.isEmpty) {
      return _NoDataCard(
        message: '✅ All sensors within normal range.\nNo active alerts.',
        isGood: true,
      );
    }

    return Column(
      children: alerts.map((a) {
        final (severity, msg, color) = a;
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(severity,
                  style: AppTextStyles.bodySmall.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                      letterSpacing: 0.8)),
              const SizedBox(height: 4),
              Text(msg,
                  style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary, fontSize: 12)),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _NoDataCard extends StatelessWidget {
  final String message;
  final bool isGood;
  const _NoDataCard({required this.message, this.isGood = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(isGood ? '✅' : 'ℹ️', style: const TextStyle(fontSize: 32)),
          const SizedBox(height: 12),
          Text(message,
              style: AppTextStyles.bodySmall.copyWith(
                  color: isGood ? AppColors.secondary : AppColors.textSecondary,
                  height: 1.5),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}