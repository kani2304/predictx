import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../machines/presentation/widgets/machine_status_badge.dart';
import '../../../machines/presentation/providers/machine_provider.dart';
import '../providers/sensor_provider.dart';
import '../widgets/sensor_gauge.dart';
import '../widgets/sensor_chart.dart';
import '../../domain/entities/sensor_reading.dart';

class SensorMonitorScreen extends ConsumerStatefulWidget {
  final String machineId;
  const SensorMonitorScreen({super.key, required this.machineId});

  @override
  ConsumerState<SensorMonitorScreen> createState() =>
      _SensorMonitorScreenState();
}

class _SensorMonitorScreenState extends ConsumerState<SensorMonitorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  Timer? _simTimer;
  bool _simulating = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    _tabCtrl.dispose();
    super.dispose();
  }

  void _toggleSimulation() {
    if (_simulating) {
      _simTimer?.cancel();
      setState(() => _simulating = false);
    } else {
      setState(() => _simulating = true);
      // Push a simulated reading every 5 seconds
      ref
          .read(simulatedSensorProvider(widget.machineId).notifier)
          .pushSimulated();
      _simTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        ref
            .read(simulatedSensorProvider(widget.machineId).notifier)
            .pushSimulated();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final machineAsync = ref.watch(machineByIdProvider(widget.machineId));
    final latestAsync  = ref.watch(latestSensorProvider(widget.machineId));
    final mqttSvc      = ref.watch(mqttServiceProvider);

    final machine = machineAsync.valueOrNull;
    final reading = latestAsync.valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: NestedScrollView(
        headerSliverBuilder: (ctx, _) => [
          SliverAppBar(
            pinned: true,
            backgroundColor: AppColors.surfaceContainer,
            leading: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(machine?.name ?? 'Sensor Monitor',
                    style: AppTextStyles.titleLarge),
                Text('LIVE MONITORING',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.primary, letterSpacing: 2)),
              ],
            ),
            actions: [
              // MQTT status indicator
              _MqttIndicator(isConnected: mqttSvc.isConnected),
              const SizedBox(width: 4),
              // Simulate button
              TextButton.icon(
                onPressed: _toggleSimulation,
                icon: Icon(
                  _simulating
                      ? Icons.stop_rounded
                      : Icons.play_arrow_rounded,
                  size: 18,
                  color: _simulating
                      ? AppColors.critical
                      : AppColors.secondary,
                ),
                label: Text(
                  _simulating ? 'STOP' : 'SIM',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: _simulating
                        ? AppColors.critical
                        : AppColors.secondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
            bottom: TabBar(
              controller: _tabCtrl,
              indicatorColor: AppColors.primary,
              labelStyle: AppTextStyles.bodySmall
                  .copyWith(fontWeight: FontWeight.w700, letterSpacing: 1),
              unselectedLabelStyle: AppTextStyles.bodySmall,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              dividerColor: AppColors.outlineVariant,
              tabs: const [
                Tab(text: 'LIVE'),
                Tab(text: 'CHARTS'),
                Tab(text: 'HISTORY'),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _LiveTab(reading: reading, machineId: widget.machineId),
            _ChartsTab(machineId: widget.machineId),
            _HistoryTab(machineId: widget.machineId),
          ],
        ),
      ),
    );
  }
}

// ── MQTT status indicator ─────────────────────────────────────────────
class _MqttIndicator extends StatelessWidget {
  final bool isConnected;
  const _MqttIndicator({required this.isConnected});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PulsingDot(
              color: isConnected ? AppColors.secondary : AppColors.critical,
              size: 7,
            ),
            const SizedBox(width: 5),
            Text(
              isConnected ? 'MQTT' : 'OFFLINE',
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 10,
                letterSpacing: 1,
                color: isConnected
                    ? AppColors.secondary
                    : AppColors.critical,
              ),
            ),
          ],
        ),
      );
}

// ── Live tab - three big gauges ───────────────────────────────────────
class _LiveTab extends StatelessWidget {
  final SensorReading? reading;
  final String machineId;
  const _LiveTab({required this.reading, required this.machineId});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Last updated
            _LastUpdatedBar(timestamp: reading?.timestamp),
            const SizedBox(height: 16),

            // ── Alert banner ─────────────────────────────────────
            if (reading != null && reading!.hasAnyCritical)
              _AlertBannerSmall(
                message: 'Critical sensor reading detected!',
                color: AppColors.critical,
              ),
            if (reading != null &&
                !reading!.hasAnyCritical &&
                reading!.hasAnyWarning)
              _AlertBannerSmall(
                message: 'Warning threshold exceeded',
                color: AppColors.warning,
              ),
            const SizedBox(height: 16),

            // ── 3 Gauges ─────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                SensorGauge(
                  value:             reading?.temperature ?? 0,
                  min:               0,
                  max:               120,
                  warningThreshold:  75,
                  criticalThreshold: 90,
                  label:             'TEMPERATURE',
                  unit:              '°C',
                  size:              110,
                ),
                SensorGauge(
                  value:             reading?.vibration ?? 0,
                  min:               0,
                  max:               20,
                  warningThreshold:  8,
                  criticalThreshold: 14,
                  label:             'VIBRATION',
                  unit:              'mm/s',
                  size:              110,
                ),
                SensorGauge(
                  value:             reading?.rpm ?? 0,
                  min:               0,
                  max:               4000,
                  warningThreshold:  3200,
                  criticalThreshold: 3800,
                  label:             'RPM',
                  unit:              'rpm',
                  size:              110,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // ── Linear bars ──────────────────────────────────────
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  LinearSensorBar(
                    value:             reading?.temperature ?? 0,
                    max:               120,
                    warningThreshold:  75,
                    criticalThreshold: 90,
                    label:             'Temperature',
                    unit:              '°C',
                    icon:              Icons.thermostat_rounded,
                  ),
                  const SizedBox(height: 16),
                  LinearSensorBar(
                    value:             reading?.vibration ?? 0,
                    max:               20,
                    warningThreshold:  8,
                    criticalThreshold: 14,
                    label:             'Vibration',
                    unit:              'mm/s',
                    icon:              Icons.waves_rounded,
                  ),
                  const SizedBox(height: 16),
                  LinearSensorBar(
                    value:             reading?.rpm ?? 0,
                    max:               4000,
                    warningThreshold:  3200,
                    criticalThreshold: 3800,
                    label:             'RPM',
                    unit:              'rpm',
                    icon:              Icons.rotate_right_rounded,
                  ),
                  const SizedBox(height: 16),
                  LinearSensorBar(
                    value:             reading?.operatingHours ?? 0,
                    max:               10000,
                    warningThreshold:  8000,
                    criticalThreshold: 9500,
                    label:             'Operating Hours',
                    unit:              'hrs',
                    icon:              Icons.access_time_rounded,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Raw reading card ──────────────────────────────────
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.data_object_rounded,
                        size: 16, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text('RAW READING',
                        style: AppTextStyles.bodySmall
                            .copyWith(letterSpacing: 1.5,
                                color: AppColors.primary)),
                    const Spacer(),
                    Text(reading?.source?.toUpperCase() ?? '—',
                        style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary, fontSize: 10)),
                  ]),
                  const SizedBox(height: 12),
                  _RawField('temperature',    '${reading?.temperature.toStringAsFixed(2) ?? '—'} °C'),
                  _RawField('vibration',      '${reading?.vibration.toStringAsFixed(3) ?? '—'} mm/s'),
                  _RawField('rpm',            '${reading?.rpm.toStringAsFixed(0) ?? '—'} rpm'),
                  _RawField('operatingHours', '${reading?.operatingHours.toStringAsFixed(1) ?? '—'} hrs'),
                  _RawField('machineId',      machineId),
                ],
              ),
            ),

            const SizedBox(height: 80),
          ],
        ),
      );
}

class _RawField extends StatelessWidget {
  final String key_;
  final String value;
  const _RawField(this.key_, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Text('"$key_": ',
              style: AppTextStyles.monospace
                  .copyWith(color: AppColors.textSecondary, fontSize: 11)),
          Text('"$value"',
              style: AppTextStyles.monospace
                  .copyWith(color: AppColors.secondary, fontSize: 11)),
        ]),
      );
}

// ── Charts tab ────────────────────────────────────────────────────────
class _ChartsTab extends ConsumerWidget {
  final String machineId;
  const _ChartsTab({required this.machineId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tempData = ref.watch(tempChartDataProvider(machineId));
    final vibData  = ref.watch(vibChartDataProvider(machineId));
    final rpmData  = ref.watch(rpmChartDataProvider(machineId));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: SensorLineChart(
              data:             tempData,
              label:            'Temperature',
              unit:             '°C',
              color:            AppColors.critical,
              warningLine:      75,
              criticalLine:     90,
              height:           160,
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: SensorLineChart(
              data:         vibData,
              label:        'Vibration',
              unit:         'mm/s',
              color:        AppColors.warning,
              warningLine:  8,
              criticalLine: 14,
              height:       160,
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: SensorLineChart(
              data:         rpmData,
              label:        'RPM',
              unit:         'rpm',
              color:        AppColors.primary,
              warningLine:  3200,
              criticalLine: 3800,
              height:       160,
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

// ── History tab ───────────────────────────────────────────────────────
class _HistoryTab extends ConsumerWidget {
  final String machineId;
  const _HistoryTab({required this.machineId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(sensorHistoryProvider(machineId));
    return historyAsync.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary)),
      error: (e, _) =>
          Center(child: Text('Error: $e', style: AppTextStyles.bodyMedium)),
      data: (readings) {
        if (readings.isEmpty) {
          return const Center(
            child: Text('No history yet. Start the simulator or connect ESP32.',
                textAlign: TextAlign.center),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: readings.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) => _HistoryRow(reading: readings[i]),
        );
      },
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final SensorReading reading;
  const _HistoryRow({required this.reading});

  @override
  Widget build(BuildContext context) {
    final hasWarn = reading.hasAnyWarning;
    final hasCrit = reading.hasAnyCritical;
    final color = hasCrit
        ? AppColors.critical
        : hasWarn
            ? AppColors.warning
            : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasCrit
              ? AppColors.critical.withOpacity(0.3)
              : AppColors.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Icon(
            hasCrit
                ? Icons.error_outline_rounded
                : hasWarn
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle_outline,
            color: color,
            size: 16,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_fmt(reading.timestamp)}',
                  style: AppTextStyles.bodySmall.copyWith(fontSize: 10,
                      color: AppColors.textSecondary),
                ),
                const SizedBox(height: 3),
                Text(
                  'T:${reading.temperature.toStringAsFixed(1)}°C  '
                  'V:${reading.vibration.toStringAsFixed(2)}mm/s  '
                  'R:${reading.rpm.toStringAsFixed(0)}rpm',
                  style: AppTextStyles.monospace.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              reading.source?.toUpperCase() ?? 'MQTT',
              style: AppTextStyles.bodySmall
                  .copyWith(fontSize: 9, color: color, letterSpacing: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(DateTime t) =>
      '${t.day.toString().padLeft(2, '0')}/${t.month.toString().padLeft(2, '0')} '
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:'
      '${t.second.toString().padLeft(2, '0')}';
}

// ── Helpers ───────────────────────────────────────────────────────────
class _LastUpdatedBar extends StatelessWidget {
  final DateTime? timestamp;
  const _LastUpdatedBar({this.timestamp});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          PulsingDot(color: AppColors.secondary, size: 7),
          const SizedBox(width: 8),
          Text('LIVE DATA',
              style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.secondary,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w700)),
          const Spacer(),
          if (timestamp != null)
            Text(
              'Updated ${_timeSince(timestamp!)}',
              style: AppTextStyles.bodySmall.copyWith(fontSize: 10),
            ),
        ],
      );

  String _timeSince(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }
}

class _AlertBannerSmall extends StatelessWidget {
  final String message;
  final Color  color;
  const _AlertBannerSmall({required this.message, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: color, size: 16),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message,
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textPrimary)),
            ),
          ],
        ),
      );
}
