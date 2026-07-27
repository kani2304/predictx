import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

class SensorGauge extends StatefulWidget {
  final double value;
  final double min;
  final double max;
  final double warningThreshold;
  final double criticalThreshold;
  final String label;
  final String unit;
  final double size;

  const SensorGauge({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.warningThreshold,
    required this.criticalThreshold,
    required this.label,
    required this.unit,
    this.size = 140,
  });

  @override
  State<SensorGauge> createState() => _SensorGaugeState();
}

class _SensorGaugeState extends State<SensorGauge>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double>   _anim;
  double _prevValue = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600));
    _anim = Tween<double>(begin: 0, end: widget.value)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
    _prevValue = widget.value;
  }

  @override
  void didUpdateWidget(SensorGauge old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _anim = Tween<double>(begin: _prevValue, end: widget.value)
          .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
      _ctrl
        ..reset()
        ..forward();
      _prevValue = widget.value;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color _colorFor(double v) {
    if (v >= widget.criticalThreshold) return AppColors.critical;
    if (v >= widget.warningThreshold) return AppColors.warning;
    return AppColors.secondary;
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _anim,
          builder: (_, __) => CustomPaint(
            painter: _GaugePainter(
              value:             _anim.value,
              min:               widget.min,
              max:               widget.max,
              warningThreshold:  widget.warningThreshold,
              criticalThreshold: widget.criticalThreshold,
              color:             _colorFor(_anim.value),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _anim.value.toStringAsFixed(1),
                    style: AppTextStyles.headlineLarge.copyWith(
                      fontSize: widget.size * 0.18,
                      color: _colorFor(_anim.value),
                      fontWeight: FontWeight.w700,
                      shadows: [
                        Shadow(
                          color: _colorFor(_anim.value).withOpacity(0.5),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    widget.unit,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: widget.size * 0.09,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        widget.label,
        style: AppTextStyles.bodySmall.copyWith(
          letterSpacing: 1.2,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

class _GaugePainter extends CustomPainter {
  final double value;
  final double min;
  final double max;
  final double warningThreshold;
  final double criticalThreshold;
  final Color  color;

  static const double _startAngle = math.pi * 0.75;
  static const double _sweepAngle = math.pi * 1.5;

  _GaugePainter({
    required this.value,
    required this.min,
    required this.max,
    required this.warningThreshold,
    required this.criticalThreshold,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.42;
    final sw     = size.width * 0.065;
    final rect   = Rect.fromCircle(center: center, radius: radius);

    // ── Background track ─────────────────────────────────────────
    canvas.drawArc(
      rect, _startAngle, _sweepAngle, false,
      Paint()
        ..color       = AppColors.cardBorder
        ..style       = PaintingStyle.stroke
        ..strokeWidth = sw
        ..strokeCap   = StrokeCap.round,
    );

    // ── Zone ticks (warning / critical bands) ────────────────────
    _drawZoneTick(canvas, center, radius + sw / 2 + 4, warningThreshold,
        AppColors.warning.withOpacity(0.5), sw * 0.3);
    _drawZoneTick(canvas, center, radius + sw / 2 + 4, criticalThreshold,
        AppColors.critical.withOpacity(0.5), sw * 0.3);

    // ── Value arc ────────────────────────────────────────────────
    final fraction = ((value - min) / (max - min)).clamp(0.0, 1.0);
    if (fraction > 0) {
      canvas.drawArc(
        rect, _startAngle, _sweepAngle * fraction, false,
        Paint()
          ..shader = SweepGradient(
            startAngle: _startAngle,
            endAngle:   _startAngle + _sweepAngle * fraction,
            colors:     [color.withOpacity(0.6), color],
            transform:  GradientRotation(_startAngle),
          ).createShader(rect)
          ..style       = PaintingStyle.stroke
          ..strokeWidth = sw
          ..strokeCap   = StrokeCap.round,
      );

      // Glow tip
      final tipAngle = _startAngle + _sweepAngle * fraction;
      final tipX = center.dx + radius * math.cos(tipAngle);
      final tipY = center.dy + radius * math.sin(tipAngle);
      canvas.drawCircle(
        Offset(tipX, tipY), sw * 0.55,
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(
        Offset(tipX, tipY), sw * 0.3,
        Paint()..color = Colors.white,
      );
    }
  }

  void _drawZoneTick(Canvas canvas, Offset center, double radius,
      double threshold, Color color, double width) {
    final fraction = ((threshold - min) / (max - min)).clamp(0.0, 1.0);
    final angle    = _startAngle + _sweepAngle * fraction;
    final inner    = radius - 8;
    final outer    = radius + 2;
    canvas.drawLine(
      Offset(center.dx + inner * math.cos(angle),
             center.dy + inner * math.sin(angle)),
      Offset(center.dx + outer * math.cos(angle),
             center.dy + outer * math.sin(angle)),
      Paint()
        ..color       = color
        ..strokeWidth = width
        ..strokeCap   = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.value != value || old.color != color;
}

// ── Compact linear bar gauge ──────────────────────────────────────────
class LinearSensorBar extends StatefulWidget {
  final double value;
  final double max;
  final double warningThreshold;
  final double criticalThreshold;
  final String label;
  final String unit;
  final IconData icon;

  const LinearSensorBar({
    super.key,
    required this.value,
    required this.max,
    required this.warningThreshold,
    required this.criticalThreshold,
    required this.label,
    required this.unit,
    required this.icon,
  });

  @override
  State<LinearSensorBar> createState() => _LinearSensorBarState();
}

class _LinearSensorBarState extends State<LinearSensorBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double>   _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _anim = Tween<double>(begin: 0, end: widget.value / widget.max)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
  }

  @override
  void didUpdateWidget(LinearSensorBar old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _anim = Tween<double>(
              begin: old.value / widget.max,
              end:   widget.value / widget.max)
          .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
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

  Color get _color {
    if (widget.value >= widget.criticalThreshold) return AppColors.critical;
    if (widget.value >= widget.warningThreshold) return AppColors.warning;
    return AppColors.secondary;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Icon(widget.icon, size: 14, color: _color),
        const SizedBox(width: 6),
        Text(widget.label,
            style: AppTextStyles.bodySmall
                .copyWith(color: AppColors.textSecondary)),
        const Spacer(),
        AnimatedBuilder(
          animation: _anim,
          builder: (_, __) => Text(
            '${widget.value.toStringAsFixed(1)} ${widget.unit}',
            style: AppTextStyles.titleMedium.copyWith(
              color: _color, fontSize: 13,
              shadows: [Shadow(
                color: _color.withOpacity(0.5), blurRadius: 6)],
            ),
          ),
        ),
      ]),
      const SizedBox(height: 6),
      Container(
        height: 6,
        decoration: BoxDecoration(
          color: AppColors.cardBorder,
          borderRadius: BorderRadius.circular(3),
        ),
        child: AnimatedBuilder(
          animation: _anim,
          builder: (_, __) => FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: _anim.value.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [_color.withOpacity(0.6), _color]),
                borderRadius: BorderRadius.circular(3),
                boxShadow: [
                  BoxShadow(
                      color: _color.withOpacity(0.4),
                      blurRadius: 4,
                      spreadRadius: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
