import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../machines/domain/entities/machine_entity.dart';
import '../../../machines/presentation/providers/machine_provider.dart';
import '../../../machines/presentation/widgets/machine_status_badge.dart';
import '../../../sensor_monitor/presentation/providers/sensor_provider.dart';
import '../../../prediction/presentation/providers/prediction_provider.dart';

class DigitalTwinScreen extends ConsumerStatefulWidget {
  final String machineId;
  const DigitalTwinScreen({super.key, required this.machineId});

  @override
  ConsumerState<DigitalTwinScreen> createState() => _DigitalTwinScreenState();
}

class _DigitalTwinScreenState extends ConsumerState<DigitalTwinScreen>
    with TickerProviderStateMixin {
  late AnimationController _rotCtrl;
  late AnimationController _pulseCtrl;
  late Animation<double> _rotAnim;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _rotCtrl = AnimationController(
      vsync: this, duration: const Duration(seconds: 8))..repeat();
    _rotAnim = Tween<double>(begin: 0, end: math.pi * 2)
        .animate(CurvedAnimation(parent: _rotCtrl, curve: Curves.linear));

    _pulseCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500))..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.8, end: 1.0)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    // Load prediction on open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(predictionNotifierProvider(widget.machineId).notifier)
          .loadLatest(widget.machineId);
    });
  }

  @override
  void dispose() {
    _rotCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final machineAsync = ref.watch(machineByIdProvider(widget.machineId));
    final sensorAsync  = ref.watch(latestSensorProvider(widget.machineId));
    final predAsync    = ref.watch(predictionNotifierProvider(widget.machineId));
    final histAsync    = ref.watch(sensorHistoryProvider(widget.machineId));

    final machine = machineAsync.valueOrNull;
    final sensor  = sensorAsync.valueOrNull;
    final pred    = predAsync.valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainer,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(machine?.name ?? 'Digital Twin',
                style: AppTextStyles.titleLarge),
            Text('DIGITAL TWIN · LIVE',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.primary, letterSpacing: 1.5)),
          ],
        ),
        actions: [
          if (machine != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: MachineStatusBadge(status: machine.status),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ── 3D-like machine visualiser ───────────────────────────
            _MachineVisualiser(
              machine:   machine,
              sensor:    sensor,
              rotAnim:   _rotAnim,
              pulseAnim: _pulseAnim,
              healthScore: pred?.healthScore,
            ),
            const SizedBox(height: 20),

            // ── Live sensor gauges row ───────────────────────────────
            _SensorRow(sensor: sensor),
            const SizedBox(height: 20),

            // ── Prediction summary ───────────────────────────────────
            if (pred != null) _PredictionSummaryCard(pred: pred),
            const SizedBox(height: 20),

            // ── History mini-charts ──────────────────────────────────
            histAsync.when(
              loading: () => const SizedBox(height: 200,
                  child: Center(child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppColors.primary))),
              error: (_, __) => const SizedBox.shrink(),
              data: (history) => _HistoryCharts(history: history),
            ),
            const SizedBox(height: 20),

            // ── Quick actions ────────────────────────────────────────
            _QuickActionsRow(machineId: widget.machineId,
                machineName: machine?.name ?? ''),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

// ── 3D Machine visualiser ─────────────────────────────────────────────
class _MachineVisualiser extends StatelessWidget {
  final MachineEntity? machine;
  final dynamic sensor;
  final Animation<double> rotAnim;
  final Animation<double> pulseAnim;
  final double? healthScore;

  const _MachineVisualiser({
    required this.machine,
    required this.sensor,
    required this.rotAnim,
    required this.pulseAnim,
    this.healthScore,
  });

  Color get _healthColor {
    final s = healthScore ?? 100;
    if (s < 30) return AppColors.critical;
    if (s < 60) return AppColors.warning;
    return AppColors.secondary;
  }

  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.all(0),
        child: SizedBox(
          height: 280,
          child: Stack(
            children: [
              // Animated background grid
              CustomPaint(
                painter: _GridBgPainter(),
                size: const Size(double.infinity, 280),
              ),

              // Rotating orbit rings
              Center(
                child: AnimatedBuilder(
                  animation: rotAnim,
                  builder: (_, __) => CustomPaint(
                    painter: _OrbitPainter(rotAnim.value, _healthColor),
                    size: const Size(220, 220),
                  ),
                ),
              ),

              // Pulsing core
              Center(
                child: AnimatedBuilder(
                  animation: pulseAnim,
                  builder: (_, __) => Transform.scale(
                    scale: pulseAnim.value,
                    child: Container(
                      width: 90, height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _healthColor.withOpacity(0.08),
                        border: Border.all(
                            color: _healthColor.withOpacity(0.5), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: _healthColor.withOpacity(0.3),
                            blurRadius: 30,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            machine != null
                                ? _iconFor(machine!.type)
                                : Icons.precision_manufacturing_outlined,
                            size: 28,
                            color: _healthColor,
                          ),
                          if (healthScore != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              '${healthScore!.toInt()}%',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: _healthColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Floating data overlays
              if (sensor != null) ...[
                Positioned(
                  top: 20, left: 20,
                  child: _FloatingDataTag(
                    label: 'TEMP',
                    value: '${sensor.temperature.toStringAsFixed(1)}°C',
                    color: sensor.isTempCritical
                        ? AppColors.critical
                        : sensor.isTempWarning
                            ? AppColors.warning
                            : AppColors.secondary,
                    icon: Icons.thermostat_rounded,
                  ),
                ),
                Positioned(
                  top: 20, right: 20,
                  child: _FloatingDataTag(
                    label: 'VIB',
                    value: '${sensor.vibration.toStringAsFixed(1)} mm/s',
                    color: sensor.isVibCritical
                        ? AppColors.critical
                        : sensor.isVibWarning
                            ? AppColors.warning
                            : AppColors.secondary,
                    icon: Icons.waves_rounded,
                  ),
                ),
                Positioned(
                  bottom: 20, left: 20,
                  child: _FloatingDataTag(
                    label: 'RPM',
                    value: sensor.rpm.toStringAsFixed(0),
                    color: sensor.isRpmCritical
                        ? AppColors.critical
                        : sensor.isRpmWarning
                            ? AppColors.warning
                            : AppColors.primary,
                    icon: Icons.rotate_right_rounded,
                  ),
                ),
                Positioned(
                  bottom: 20, right: 20,
                  child: _FloatingDataTag(
                    label: 'HRS',
                    value: sensor.operatingHours.toStringAsFixed(0),
                    color: AppColors.textSecondary,
                    icon: Icons.access_time_rounded,
                  ),
                ),
              ],

              // Machine name overlay
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        AppColors.background.withOpacity(0.9),
                        Colors.transparent,
                      ],
                    ),
                    borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(16)),
                  ),
                  child: Row(children: [
                    if (machine != null) ...[
                      Text(machine!.name,
                          style: AppTextStyles.titleLarge),
                      const SizedBox(width: 10),
                      Text('· ${machine!.location}',
                          style: AppTextStyles.bodySmall),
                    ],
                    const Spacer(),
                    PulsingDot(color: _healthColor, size: 7),
                    const SizedBox(width: 6),
                    Text('LIVE',
                        style: AppTextStyles.bodySmall.copyWith(
                            color: _healthColor,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            ],
          ),
        ),
      );

  IconData _iconFor(MachineType type) => switch (type) {
        MachineType.motor      => Icons.electric_bolt_rounded,
        MachineType.pump       => Icons.water_drop_rounded,
        MachineType.conveyor   => Icons.conveyor_belt,
        MachineType.compressor => Icons.air_rounded,
        MachineType.generator  => Icons.battery_charging_full_rounded,
        _                      => Icons.settings_rounded,
      };
}

class _OrbitPainter extends CustomPainter {
  final double angle;
  final Color color;
  const _OrbitPainter(this.angle, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final paintRing = Paint()
      ..color       = color.withOpacity(0.12)
      ..style       = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (final r in [55.0, 80.0, 105.0]) {
      canvas.drawCircle(c, r, paintRing);
    }

    // Orbiting dots
    final dotPaint = Paint()..color = color;
    for (final entry in [
      (55.0, 0.0),
      (80.0, math.pi * 0.7),
      (105.0, math.pi * 1.3),
    ]) {
      final r = entry.$1;
      final off = entry.$2;
      final x = c.dx + r * math.cos(angle + off);
      final y = c.dy + r * math.sin(angle + off);
      canvas.drawCircle(
        Offset(x, y), 4,
        dotPaint
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(Offset(x, y), 2, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => old.angle != angle;
}

class _GridBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color       = AppColors.primary.withOpacity(0.04)
      ..strokeWidth = 1;
    const spacing = 32.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

class _FloatingDataTag extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _FloatingDataTag({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.background.withOpacity(0.85),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label,
                  style: AppTextStyles.bodySmall
                      .copyWith(fontSize: 9, letterSpacing: 0.5)),
              Text(value,
                  style: AppTextStyles.titleMedium
                      .copyWith(color: color, fontSize: 12)),
            ],
          ),
        ]),
      );
}

// ── Sensor row ────────────────────────────────────────────────────────
class _SensorRow extends StatelessWidget {
  final dynamic sensor;
  const _SensorRow({required this.sensor});

  @override
  Widget build(BuildContext context) {
    if (sensor == null) {
      return GlassCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.hourglass_empty_rounded,
                size: 16, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Text('Waiting for sensor data…',
                style: AppTextStyles.bodySmall),
          ],
        ),
      );
    }
    return Row(
      children: [
        Expanded(child: _SensorCard(
          label: 'TEMPERATURE', value: '${sensor.temperature.toStringAsFixed(1)}°C',
          subLabel: sensor.isTempCritical ? 'CRITICAL' : sensor.isTempWarning ? 'WARNING' : 'NORMAL',
          color: sensor.isTempCritical ? AppColors.critical : sensor.isTempWarning ? AppColors.warning : AppColors.secondary,
          icon: Icons.thermostat_rounded,
        )),
        const SizedBox(width: 10),
        Expanded(child: _SensorCard(
          label: 'VIBRATION', value: '${sensor.vibration.toStringAsFixed(2)}',
          subLabel: 'mm/s',
          color: sensor.isVibCritical ? AppColors.critical : sensor.isVibWarning ? AppColors.warning : AppColors.secondary,
          icon: Icons.waves_rounded,
        )),
        const SizedBox(width: 10),
        Expanded(child: _SensorCard(
          label: 'RPM', value: sensor.rpm.toStringAsFixed(0),
          subLabel: sensor.isRpmWarning ? 'HIGH' : 'NORMAL',
          color: sensor.isRpmCritical ? AppColors.critical : sensor.isRpmWarning ? AppColors.warning : AppColors.primary,
          icon: Icons.rotate_right_rounded,
        )),
      ],
    );
  }
}

class _SensorCard extends StatelessWidget {
  final String label;
  final String value;
  final String subLabel;
  final Color color;
  final IconData icon;
  const _SensorCard({required this.label, required this.value,
      required this.subLabel, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(value,
              style: AppTextStyles.headlineMedium
                  .copyWith(color: color, fontSize: 18)),
          const SizedBox(height: 2),
          Text(label,
              style: AppTextStyles.bodySmall
                  .copyWith(fontSize: 9, letterSpacing: 0.5)),
          Text(subLabel,
              style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 9, color: color, fontWeight: FontWeight.w700)),
        ]),
      );
}

// ── Prediction summary card ───────────────────────────────────────────
class _PredictionSummaryCard extends StatelessWidget {
  final dynamic pred;
  const _PredictionSummaryCard({required this.pred});

  @override
  Widget build(BuildContext context) {
    final color = pred.healthScore > 70
        ? AppColors.secondary
        : pred.healthScore > 30
            ? AppColors.warning
            : AppColors.critical;
    return GlassCard(
      borderColor: color.withOpacity(0.3),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.psychology_rounded,
                size: 16, color: AppColors.secondary),
            const SizedBox(width: 8),
            Text('AI PREDICTION',
                style: AppTextStyles.bodySmall.copyWith(
                    letterSpacing: 1.5, color: AppColors.secondary)),
          ]),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _PredMetric(label: 'Health', value: '${pred.healthScore.toInt()}%', color: color),
              _PredMetric(label: 'Fail Prob', value: '${(pred.failureProbability * 100).toStringAsFixed(1)}%',
                  color: pred.failureProbability > 0.5 ? AppColors.critical : AppColors.secondary),
              _PredMetric(label: 'RUL', value: '${pred.rul.toStringAsFixed(0)}d',
                  color: pred.rul < 14 ? AppColors.critical : AppColors.secondary),
              _PredMetric(label: 'Status',
                  value: pred.status.label.toUpperCase(), color: color),
            ],
          ),
        ],
      ),
    );
  }
}

class _PredMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _PredMetric({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value,
            style: AppTextStyles.headlineMedium.copyWith(color: color, fontSize: 18)),
        const SizedBox(height: 2),
        Text(label,
            style: AppTextStyles.bodySmall.copyWith(fontSize: 10)),
      ]);
}

// ── History charts ────────────────────────────────────────────────────
class _HistoryCharts extends StatelessWidget {
  final List<dynamic> history;
  const _HistoryCharts({required this.history});

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) return const SizedBox.shrink();

    final tempSpots = history.asMap().entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.temperature))
        .toList();
    final vibSpots = history.asMap().entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.vibration))
        .toList();

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.show_chart_rounded,
                size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            Text('SENSOR HISTORY',
                style: AppTextStyles.bodySmall
                    .copyWith(letterSpacing: 1.5, color: AppColors.primary)),
            const Spacer(),
            Text('Last ${history.length} readings',
                style: AppTextStyles.bodySmall.copyWith(fontSize: 10)),
          ]),
          const SizedBox(height: 16),
          _MiniChart(spots: tempSpots, color: AppColors.critical, label: 'Temperature °C'),
          const SizedBox(height: 12),
          _MiniChart(spots: vibSpots, color: AppColors.warning, label: 'Vibration mm/s'),
        ],
      ),
    );
  }
}

class _MiniChart extends StatelessWidget {
  final List<FlSpot> spots;
  final Color color;
  final String label;
  const _MiniChart({required this.spots, required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
                width: 12, height: 3,
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 6),
            Text(label,
                style: AppTextStyles.bodySmall.copyWith(fontSize: 10)),
            const Spacer(),
            if (spots.isNotEmpty)
              Text(spots.last.y.toStringAsFixed(1),
                  style: AppTextStyles.bodySmall
                      .copyWith(color: color, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
          SizedBox(
            height: 50,
            child: LineChart(
              LineChartData(
                minY: spots.map((s) => s.y).reduce((a, b) => a < b ? a : b) * 0.9,
                maxY: spots.map((s) => s.y).reduce((a, b) => a > b ? a : b) * 1.1,
                gridData:    const FlGridData(show: false),
                borderData:  FlBorderData(show: false),
                titlesData:  const FlTitlesData(
                  leftTitles:   AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles:  AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles:    AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: color,
                    barWidth: 2,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          color.withOpacity(0.2),
                          color.withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 300),
            ),
          ),
        ],
      );
}

// ── Quick actions ─────────────────────────────────────────────────────
class _QuickActionsRow extends StatelessWidget {
  final String machineId;
  final String machineName;
  const _QuickActionsRow({required this.machineId, required this.machineName});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          _ActionTile(
            icon: Icons.psychology_rounded,
            label: 'Run\nPrediction',
            color: AppColors.secondary,
            onTap: () => context.push('/prediction/$machineId'),
          ),
          const SizedBox(width: 10),
          _ActionTile(
            icon: Icons.camera_alt_outlined,
            label: 'Defect\nScan',
            color: AppColors.critical,
            onTap: () => context.push(
                '${RouteNames.defectScan}?machineId=$machineId'),
          ),
          const SizedBox(width: 10),
          _ActionTile(
            icon: Icons.smart_toy_outlined,
            label: 'AI\nCopilot',
            color: const Color(0xFF06B6D4),
            onTap: () => context.push(
                '${RouteNames.aiCopilot}?machineId=$machineId&machineName=$machineName'),
          ),
          const SizedBox(width: 10),
          _ActionTile(
            icon: Icons.build_circle_outlined,
            label: 'Work\nOrders',
            color: AppColors.warning,
            onTap: () => context.push(
                '${RouteNames.maintenance}?machineId=$machineId&machineName=$machineName'),
          ),
        ],
      );
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionTile({required this.icon, required this.label,
      required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withOpacity(0.3)),
            ),
            child: Column(children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 6),
              Text(label,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 10, color: color, height: 1.3)),
            ]),
          ),
        ),
      );
}
