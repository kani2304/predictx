import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/machine_entity.dart';

class MachineStatusBadge extends StatelessWidget {
  final MachineStatus status;
  final bool compact;
  const MachineStatusBadge({super.key, required this.status, this.compact = false});

  Color get _color => switch (status) {
    MachineStatus.healthy  => AppColors.secondary,
    MachineStatus.warning  => AppColors.warning,
    MachineStatus.critical => AppColors.critical,
    MachineStatus.offline  => AppColors.textSecondary,
  };

  IconData get _icon => switch (status) {
    MachineStatus.healthy  => Icons.check_circle_outline,
    MachineStatus.warning  => Icons.warning_amber_rounded,
    MachineStatus.critical => Icons.error_outline_rounded,
    MachineStatus.offline  => Icons.power_off_outlined,
  };

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 300),
    padding: EdgeInsets.symmetric(
      horizontal: compact ? 8 : 10,
      vertical: compact ? 3 : 5,
    ),
    decoration: BoxDecoration(
      color: _color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _color.withOpacity(0.4)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!compact) ...[
          Icon(_icon, color: _color, size: 12),
          const SizedBox(width: 4),
        ],
        Text(
          status.label.toUpperCase(),
          style: AppTextStyles.bodySmall.copyWith(
            color: _color,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      ],
    ),
  );
}

// ── Pulsing dot for live/critical ─────────────────────────────────────
class PulsingDot extends StatefulWidget {
  final Color color;
  final double size;
  const PulsingDot({super.key, required this.color, this.size = 8});

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _anim,
    builder: (_, __) => Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.color.withOpacity(_anim.value),
        boxShadow: [
          BoxShadow(
            color: widget.color.withOpacity(_anim.value * 0.6),
            blurRadius: widget.size,
            spreadRadius: 1,
          ),
        ],
      ),
    ),
  );
}

// ── Machine type icon ─────────────────────────────────────────────────
class MachineTypeIcon extends StatelessWidget {
  final MachineType type;
  final double size;
  final Color? color;
  const MachineTypeIcon({super.key, required this.type, this.size = 24, this.color});

  IconData get _icon => switch (type) {
    MachineType.lathe      => Icons.rotate_right_rounded,
    MachineType.milling    => Icons.settings_rounded,
    MachineType.drilling   => Icons.hardware_rounded,
    MachineType.motor      => Icons.electric_bolt_rounded,
    MachineType.pump       => Icons.water_drop_rounded,
    MachineType.conveyor   => Icons.conveyor_belt,
    MachineType.compressor => Icons.air_rounded,
    MachineType.generator  => Icons.battery_charging_full_rounded,
  };

  @override
  Widget build(BuildContext context) =>
      Icon(_icon, size: size, color: color ?? AppColors.primary);
}
