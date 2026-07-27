import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

// ─────────────────────────────────────────────────────────────────────────────
// GLASS CARD
// Per spec: semi-transparent fill (#161D1F @ 70%), 16px backdrop blur,
// 1px gradient border (top-left rgba(255,255,255,0.10) → bottom-right 0.02),
// 16px border radius for primary containers.
// ─────────────────────────────────────────────────────────────────────────────
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final Color? fillColor;
  final double radius;
  final List<BoxShadow>? shadow;
  final bool glowOnTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.borderColor,
    this.fillColor,
    this.radius = 16,
    this.shadow,
    this.glowOnTap = false,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(radius),
            splashColor: AppColors.primary.withOpacity(0.06),
            highlightColor: AppColors.primary.withOpacity(0.03),
            child: Container(
              decoration: BoxDecoration(
                color: fillColor ?? AppColors.glassFill,
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: borderColor ?? AppColors.glassWhite,
                  width: 1,
                ),
                boxShadow: shadow ?? AppColors.cardShadow,
              ),
              padding: padding,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION HEADER — label-sm style, Geist, uppercase tracking
// ─────────────────────────────────────────────────────────────────────────────
class PxSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const PxSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title.toUpperCase(), style: AppTextStyles.labelSmall),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: AppTextStyles.bodySmall),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// STATUS BADGE — pill shape, colored bg + text
// ─────────────────────────────────────────────────────────────────────────────
class PxStatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;

  const PxStatusBadge({
    super.key,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  factory PxStatusBadge.healthy() => const PxStatusBadge(
        label: 'Healthy',
        color: AppColors.healthy,
        bgColor: AppColors.healthyBg,
      );
  factory PxStatusBadge.warning() => const PxStatusBadge(
        label: 'Warning',
        color: AppColors.warning,
        bgColor: AppColors.warningBg,
      );
  factory PxStatusBadge.critical() => const PxStatusBadge(
        label: 'Critical',
        color: AppColors.critical,
        bgColor: AppColors.criticalBg,
      );
  factory PxStatusBadge.offline() => const PxStatusBadge(
        label: 'Offline',
        color: AppColors.textSecondary,
        bgColor: AppColors.surfaceVariant,
      );

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3), width: 1),
        ),
        child: Text(
          label.toUpperCase(),
          style: AppTextStyles.statusBadge.copyWith(color: color),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// METRIC CARD — glass card variant for KPI numbers
// ─────────────────────────────────────────────────────────────────────────────
class PxMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
  final Color? color;
  final String? trend;
  final VoidCallback? onTap;

  const PxMetricCard({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.color,
    this.trend,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primaryText;
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: c.withOpacity(0.7)),
                const SizedBox(width: 6),
              ],
              Text(label.toUpperCase(), style: AppTextStyles.labelSmall),
              const Spacer(),
              if (trend != null)
                Text(trend!,
                    style: AppTextStyles.labelXSmall.copyWith(
                      color: trend!.startsWith('+')
                          ? AppColors.healthy
                          : AppColors.critical,
                    )),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(value,
                  style: AppTextStyles.dataFocus.copyWith(color: c)),
              if (unit != null) ...[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(unit!,
                      style: AppTextStyles.labelSmall
                          .copyWith(color: c.withOpacity(0.6))),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PAGE HEADER — app bar style header for screens
// ─────────────────────────────────────────────────────────────────────────────
class PxPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;

  const PxPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.headlineMedium),
                if (subtitle != null)
                  Text(subtitle!,
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppColors.primaryDim,
                              letterSpacing: 1.5)),
              ],
            ),
          ),
          if (actions != null) ...actions!,
        ],
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// PRIMARY BUTTON — solid cyan fill, black text, glow on hover
// Per spec: solid #00D1FF, scale 1.02x on hover, cyan glow
// ─────────────────────────────────────────────────────────────────────────────
class PxButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool isLoading;
  final bool loading; // legacy alias
  final bool outlined;
  final Color? color;
  final double height;

  const PxButton({
    super.key,
    required this.label,
    this.onTap,
    this.icon,
    this.isLoading = false,
    this.loading = false,
    this.outlined = false,
    this.color,
    this.height = 48,
  });

  @override
  State<PxButton> createState() => _PxButtonState();
}

class _PxButtonState extends State<PxButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween<double>(begin: 1, end: 1.02).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.color ?? AppColors.primary;
    final isOutlined = widget.outlined;
    final disabled = widget.onTap == null && !widget.isLoading;

    return ScaleTransition(
      scale: _scale,
      child: GestureDetector(
        onTapDown: (_) => _ctrl.forward(),
        onTapUp: (_) => _ctrl.reverse(),
        onTapCancel: () => _ctrl.reverse(),
        child: SizedBox(
          width: double.infinity,
          height: widget.height,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.isLoading ? null : widget.onTap,
              borderRadius: BorderRadius.circular(8),
              child: Opacity(
                opacity: disabled ? 0.45 : 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: isOutlined ? Colors.transparent : accent,
                    borderRadius: BorderRadius.circular(8),
                    border: isOutlined
                        ? Border.all(color: accent, width: 1.5)
                        : null,
                    boxShadow: isOutlined || disabled
                        ? null
                        : [
                            BoxShadow(
                              color: accent.withOpacity(0.30),
                              blurRadius: 15,
                            ),
                          ],
                  ),
                  alignment: Alignment.center,
                  child: (widget.isLoading || widget.loading)
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(
                                isOutlined ? accent : AppColors.onPrimary),
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.icon != null) ...[
                              Icon(widget.icon, size: 18,
                                  color: isOutlined
                                      ? accent
                                      : AppColors.onPrimary),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              widget.label,
                              style: isOutlined
                                  ? AppTextStyles.buttonSecondary
                                      .copyWith(color: accent)
                                  : AppTextStyles.buttonPrimary,
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


// ─────────────────────────────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────────────────────────────
// HEALTH BAR — horizontal progress bar with color-coded fill
// ─────────────────────────────────────────────────────────────────────────────
class PxHealthBar extends StatelessWidget {
  final double score; // 0–100
  final double height;
  final bool showLabel;

  const PxHealthBar({
    super.key,
    required this.score,
    this.height = 6,
    this.showLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.healthColor(score);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: Stack(
            children: [
              Container(
                height: height,
                color: AppColors.surfaceVariant,
              ),
              FractionallySizedBox(
                widthFactor: (score / 100).clamp(0.0, 1.0),
                child: Container(
                  height: height,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(height),
                    boxShadow: [
                      BoxShadow(
                          color: color.withOpacity(0.5),
                          blurRadius: 4)
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showLabel) ...[
          const SizedBox(height: 4),
          Text('${score.toInt()}%',
              style: AppTextStyles.labelSmall.copyWith(color: color)),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EMPTY STATE
// ─────────────────────────────────────────────────────────────────────────────
class PxEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? message; // legacy alias for subtitle
  final Widget? action;

  const PxEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: Icon(icon, size: 32, color: AppColors.textHint),
            ),
            const SizedBox(height: 16),
            Text(title, style: AppTextStyles.titleMedium),
            if ((subtitle ?? message) != null) ...[
              const SizedBox(height: 6),
              Text((subtitle ?? message)!,
                  style: AppTextStyles.bodySmall,
                  textAlign: TextAlign.center),
            ],
            if (action != null) ...[
              const SizedBox(height: 20),
              action!,
            ],
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// LOADING
// ─────────────────────────────────────────────────────────────────────────────
class PxLoading extends StatelessWidget {
  final String? message;
  const PxLoading({super.key, this.message});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 36,
              height: 36,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
                backgroundColor: AppColors.surfaceVariant,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 14),
              Text(message!,
                  style: AppTextStyles.labelSmall
                      .copyWith(color: AppColors.textHint)),
            ],
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// NAV ITEM — sidebar / nav rail item
// Active state: cyan text + left 3px bar indicator per spec
// ─────────────────────────────────────────────────────────────────────────────
class PxNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final int? badge;

  const PxNavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: isActive ? AppColors.sidebarActive : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isActive
                ? Border(
                    left: BorderSide(
                        color: AppColors.sidebarActiveBorder, width: 3))
                : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon,
                  size: 20,
                  color: isActive
                      ? AppColors.primaryDim
                      : AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label,
                    style: isActive
                        ? AppTextStyles.sidebarItemActive
                            .copyWith(color: AppColors.primaryDim)
                        : AppTextStyles.sidebarItem),
              ),
              if (badge != null && badge! > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.critical.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppColors.critical.withOpacity(0.4)),
                  ),
                  child: Text('$badge',
                      style: AppTextStyles.labelXSmall
                          .copyWith(color: AppColors.critical)),
                ),
            ],
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// DIVIDER — thin, tonal
// ─────────────────────────────────────────────────────────────────────────────
class NeonDivider extends StatelessWidget {
  final Color? color;
  final double height;

  const NeonDivider({super.key, this.color, this.height = 1});

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
          color: color ?? AppColors.outlineVariant,
          borderRadius: BorderRadius.circular(height),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// ICON BUTTON — circular glass button
// ─────────────────────────────────────────────────────────────────────────────
class PxIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color? color;
  final double size;
  final String? tooltip;

  const PxIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.color,
    this.size = 40,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textSecondary;
    final btn = GlassCard(
      padding: EdgeInsets.zero,
      radius: size / 2,
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(icon, size: size * 0.45, color: c),
      ),
    );
    if (tooltip != null) return Tooltip(message: tooltip!, child: btn);
    return btn;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CYBER BUTTON — full-width primary action (design-system aligned)
// ─────────────────────────────────────────────────────────────────────────────
typedef CyberButton = PxButton;

// ─────────────────────────────────────────────────────────────────────────────
// Deprecated aliases — keep for backward compatibility
// ─────────────────────────────────────────────────────────────────────────────
typedef PxCard = GlassCard;
typedef StatusBadge = PxStatusBadge;
typedef LoadingWidget = PxLoading;
