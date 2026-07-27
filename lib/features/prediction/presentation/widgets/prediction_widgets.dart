import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/prediction_result.dart';

// ── Big health gauge ──────────────────────────────────────────────────
class HealthScoreGauge extends StatefulWidget {
  final double score;
  final HealthStatus status;
  final double size;
  const HealthScoreGauge({
    super.key,
    required this.score,
    required this.status,
    this.size = 200,
  });

  @override
  State<HealthScoreGauge> createState() => _HealthScoreGaugeState();
}

class _HealthScoreGaugeState extends State<HealthScoreGauge>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _anim = Tween<double>(begin: 0, end: widget.score)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
  }

  @override
  void didUpdateWidget(HealthScoreGauge old) {
    super.didUpdateWidget(old);
    if (old.score != widget.score) {
      _anim = Tween<double>(begin: old.score, end: widget.score)
          .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
      _ctrl
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color get _color => switch (widget.status) {
        HealthStatus.healthy  => AppColors.secondary,
        HealthStatus.warning  => AppColors.warning,
        HealthStatus.critical => AppColors.critical,
      };

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _anim,
          builder: (_, __) => CustomPaint(
            painter: _HealthGaugePainter(
              score: _anim.value,
              color: _color,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${_anim.value.toInt()}',
                    style: AppTextStyles.displayLarge.copyWith(
                      fontSize: widget.size * 0.22,
                      color: _color,
                      fontWeight: FontWeight.w700,
                      shadows: [Shadow(color: _color.withOpacity(0.6), blurRadius: 20)],
                    ),
                  ),
                  Text(
                    'HEALTH SCORE',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: widget.size * 0.07,
                      letterSpacing: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: _color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _color.withOpacity(0.4)),
                    ),
                    child: Text(
                      widget.status.label.toUpperCase(),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: _color,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _HealthGaugePainter extends CustomPainter {
  final double score;
  final Color color;
  static const _start = math.pi * 0.75;
  static const _sweep = math.pi * 1.5;

  const _HealthGaugePainter({required this.score, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c    = Offset(size.width / 2, size.height / 2);
    final r    = size.width * 0.44;
    final rect = Rect.fromCircle(center: c, radius: r);
    final sw   = size.width * 0.06;

    // Track
    canvas.drawArc(rect, _start, _sweep, false,
        Paint()
          ..color       = AppColors.cardBorder
          ..style       = PaintingStyle.stroke
          ..strokeWidth = sw
          ..strokeCap   = StrokeCap.round);

    // Zones: green 70-100, yellow 30-70, red 0-30
    _drawZoneArc(canvas, rect, sw, 0, 30,  AppColors.critical.withOpacity(0.15));
    _drawZoneArc(canvas, rect, sw, 30, 70, AppColors.warning.withOpacity(0.10));
    _drawZoneArc(canvas, rect, sw, 70, 100, AppColors.secondary.withOpacity(0.10));

    // Value arc
    final frac = (score / 100).clamp(0.0, 1.0);
    if (frac > 0) {
      canvas.drawArc(rect, _start, _sweep * frac, false,
          Paint()
            ..shader = SweepGradient(
              startAngle: _start,
              endAngle:   _start + _sweep * frac,
              colors:     [color.withOpacity(0.5), color],
              transform:  GradientRotation(_start),
            ).createShader(rect)
            ..style       = PaintingStyle.stroke
            ..strokeWidth = sw
            ..strokeCap   = StrokeCap.round);

      // Glow tip
      final tipAngle = _start + _sweep * frac;
      final tip = Offset(c.dx + r * math.cos(tipAngle), c.dy + r * math.sin(tipAngle));
      canvas.drawCircle(tip, sw * 0.6,
          Paint()..color = color..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
      canvas.drawCircle(tip, sw * 0.3, Paint()..color = Colors.white);
    }

    // Tick marks at 30 and 70
    for (final mark in [30.0, 70.0]) {
      final a = _start + _sweep * (mark / 100);
      final inner = r - sw * 0.8;
      final outer = r + sw * 0.2;
      canvas.drawLine(
        Offset(c.dx + inner * math.cos(a), c.dy + inner * math.sin(a)),
        Offset(c.dx + outer * math.cos(a), c.dy + outer * math.sin(a)),
        Paint()..color = AppColors.cardBorder..strokeWidth = 2..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawZoneArc(Canvas canvas, Rect rect, double sw,
      double from, double to, Color color) {
    final startA  = _start + _sweep * (from / 100);
    final sweepA  = _sweep * ((to - from) / 100);
    canvas.drawArc(rect, startA, sweepA, false,
        Paint()
          ..color       = color
          ..style       = PaintingStyle.stroke
          ..strokeWidth = sw);
  }

  @override
  bool shouldRepaint(_HealthGaugePainter old) =>
      old.score != score || old.color != color;
}

// ── Trend chart ───────────────────────────────────────────────────────
class HealthTrendChart extends StatelessWidget {
  final List<TrendPoint> trend;
  final HealthStatus status;
  const HealthTrendChart({
    super.key,
    required this.trend,
    required this.status,
  });

  Color get _color => switch (status) {
        HealthStatus.healthy  => AppColors.secondary,
        HealthStatus.warning  => AppColors.warning,
        HealthStatus.critical => AppColors.critical,
      };

  @override
  Widget build(BuildContext context) {
    if (trend.isEmpty) {
      return const SizedBox(
        height: 120,
        child: Center(child: Text('No trend data yet')),
      );
    }

    final spots = trend.asMap().entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.healthScore))
        .toList();

    return SizedBox(
      height: 140,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: 100,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 25,
            getDrawingHorizontalLine: (_) => FlLine(
              color: AppColors.cardBorder,
              strokeWidth: 1,
              dashArray: [4, 4],
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                interval: 25,
                getTitlesWidget: (v, _) => Text('${v.toInt()}',
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 9, color: AppColors.textSecondary)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: (spots.length / 4).ceilToDouble().clamp(1, double.infinity),
                getTitlesWidget: (v, _) {
                  final idx = v.toInt();
                  if (idx < 0 || idx >= trend.length) return const SizedBox.shrink();
                  final d = trend[idx].date;
                  return Text(
                    '${d.day}/${d.month}',
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 9, color: AppColors.textSecondary),
                  );
                },
              ),
            ),
            topTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          extraLinesData: ExtraLinesData(horizontalLines: [
            HorizontalLine(y: 70, color: AppColors.secondary.withOpacity(0.4),
                strokeWidth: 1, dashArray: [4, 3],
                label: HorizontalLineLabel(show: true, labelResolver: (_) => 'GOOD',
                    alignment: Alignment.topRight,
                    style: TextStyle(fontSize: 9, color: AppColors.secondary))),
            HorizontalLine(y: 30, color: AppColors.critical.withOpacity(0.4),
                strokeWidth: 1, dashArray: [4, 3],
                label: HorizontalLineLabel(show: true, labelResolver: (_) => 'CRIT',
                    alignment: Alignment.topRight,
                    style: TextStyle(fontSize: 9, color: AppColors.critical))),
          ]),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: _color,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_color.withOpacity(0.25), _color.withOpacity(0.0)],
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(milliseconds: 400),
      ),
    );
  }
}

// ── Feature importance bar chart ──────────────────────────────────────
class FeatureImportanceChart extends StatelessWidget {
  final Map<String, double> importance;
  const FeatureImportanceChart({super.key, required this.importance});

  static const _labels = {
    'temperature':    'Temperature',
    'vibration':      'Vibration',
    'rpm':            'RPM',
    'operatingHours': 'Op. Hours',
    'tempRollingMean': 'Temp Trend',
    'vibRollingStd':   'Vib Std Dev',
    'rpmDeviation':    'RPM Dev',
  };

  @override
  Widget build(BuildContext context) {
    if (importance.isEmpty) return const SizedBox.shrink();
    final sorted = importance.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      children: sorted.map((entry) {
        final label = _labels[entry.key] ?? entry.key;
        final pct   = entry.value.clamp(0.0, 1.0);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              SizedBox(
                width: 90,
                child: Text(label,
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Stack(
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppColors.cardBorder,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: pct,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.primary.withOpacity(0.6), AppColors.primary],
                          ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text('${(pct * 100).toInt()}%',
                  style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600)),
            ],
          ),
        );
      }).toList(),
    );
  }
}
