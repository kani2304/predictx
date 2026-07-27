import 'package:flutter/material.dart';

/// PredictX Design System — Color Tokens
/// Sourced from predictx_design_system/DESIGN.md
/// "Industrial Premium" aesthetic — deep navy + electric cyan
class AppColors {
  AppColors._();

  // ── Surface Hierarchy ─────────────────────────────────────────────
  // Use these in order from darkest (background) to lightest (cards/overlays)
  static const Color background              = Color(0xFF0E1417); // surface / surface-dim
  static const Color surfaceContainerLowest  = Color(0xFF090F12); // deepest bg, modal scrim
  static const Color surfaceContainerLow     = Color(0xFF161D1F); // subtle raised surface
  static const Color surface                 = Color(0xFF0E1417); // base cards
  static const Color surfaceContainer        = Color(0xFF1A2123); // nav, panels
  static const Color surfaceContainerHigh    = Color(0xFF242B2E); // elevated cards
  static const Color surfaceVariant          = Color(0xFF2F3639); // input fills, chips
  static const Color surfaceContainerHighest = Color(0xFF2F3639); // topmost interactive
  static const Color surfaceBright           = Color(0xFF333A3D); // hover states

  // ── Backwards-compat aliases (used across existing screens) ───────
  static const Color cardBorder     = Color(0xFF3C494E); // outline-variant
  static const Color navyLight      = Color(0xFF1A2123); // surfaceContainer alias
  static const Color navy           = Color(0xFF0E1417); // surface alias
  static const Color glassOverlay   = Color(0x08FFFFFF);

  // ── Brand Primary — Electric Blue / Cyan ─────────────────────────
  // #00D1FF is the "action" cyan; #A4E6FF is the readable text variant
  static const Color primary            = Color(0xFF00D1FF); // primary-container (CTAs, glows)
  static const Color primaryDim         = Color(0xFF4CD6FF); // primary-fixed-dim (active icons)
  static const Color primaryText        = Color(0xFFA4E6FF); // primary (text on dark bg)
  static const Color primaryContainer   = Color(0xFF00D1FF); // primary-container
  static const Color onPrimary          = Color(0xFF003543); // on-primary
  static const Color onPrimaryContainer = Color(0xFF00566A); // on-primary-container
  static const Color inversePrimary     = Color(0xFF00677F); // inverse-primary

  // ── Secondary — Aqua / Cyan tint ─────────────────────────────────
  static const Color secondary            = Color(0xFF00EEFC); // secondary-container
  static const Color secondaryDim         = Color(0xFF00DBE9); // secondary-fixed-dim
  static const Color secondaryText        = Color(0xFFD3FBFF); // secondary (readable)
  static const Color onSecondary          = Color(0xFF00363A);
  static const Color onSecondaryContainer = Color(0xFF00686F);

  // ── Tertiary — Emerald Green (Healthy state) ──────────────────────
  static const Color tertiary            = Color(0xFF68F5B8); // tertiary
  static const Color tertiaryContainer   = Color(0xFF46D89D); // tertiary-container
  static const Color tertiaryDim         = Color(0xFF4EDEA3); // tertiary-fixed-dim
  static const Color onTertiary          = Color(0xFF003824);
  static const Color onTertiaryContainer = Color(0xFF005A3C);

  // ── Status ────────────────────────────────────────────────────────
  // Healthy = Emerald, Warning = Amber (muted), Critical = Crimson
  static const Color healthy  = Color(0xFF4EDEA3); // tertiaryDim — emerald pulse
  static const Color warning  = Color(0xFFFFB74D); // muted amber, non-alarm
  static const Color critical = Color(0xFFFFB4AB); // error token — muted crimson
  static const Color info     = Color(0xFF00D1FF); // primary cyan

  // ── Status backgrounds ────────────────────────────────────────────
  static const Color healthyBg  = Color(0xFF00281A); // deep emerald tint
  static const Color warningBg  = Color(0xFF261A00); // deep amber tint
  static const Color criticalBg = Color(0xFF93000A); // error-container
  static const Color infoBg     = Color(0xFF00566A); // on-primary-container tint

  // ── Error tokens ──────────────────────────────────────────────────
  static const Color error          = Color(0xFFFFB4AB);
  static const Color onError        = Color(0xFF690005);
  static const Color errorContainer = Color(0xFF93000A);

  // ── Text ──────────────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFFDDE3E7); // on-surface
  static const Color textSecondary = Color(0xFFBBC9CF); // on-surface-variant
  static const Color textHint      = Color(0xFF859399); // outline
  static const Color textInverse   = Color(0xFF2B3134); // inverse-on-surface

  // ── Outline / Borders ─────────────────────────────────────────────
  static const Color outline        = Color(0xFF859399); // outline
  static const Color outlineVariant = Color(0xFF3C494E); // outline-variant (subtle borders)

  // ── Sidebar / Nav ─────────────────────────────────────────────────
  static const Color sidebarText         = Color(0xFFDDE3E7);
  static const Color sidebarTextMuted    = Color(0x99BBC9CF);
  static const Color sidebarTextSection  = Color(0x4DBBC9CF);
  static const Color sidebarActive       = Color(0x2000D1FF);
  static const Color sidebarActiveBorder = Color(0xFF00D1FF);

  // ── Glass / Overlay ───────────────────────────────────────────────
  // Per spec: cards = #161D1F at 70% opacity, border = gradient white 10%→2%
  static const Color glassWhite  = Color(0x1AFFFFFF); // 10% white — top/left border edge
  static const Color glassBorder = Color(0x0AFFFFFF); // 4% white  — bottom/right border edge
  static const Color glassFill   = Color(0xB3161D1F); // surfaceContainerLow @ 70%

  // ── Gradients ─────────────────────────────────────────────────────
  /// Primary CTA button fill
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF00D1FF), Color(0xFF0099CC)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Page background — very subtle depth
  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF090F12), Color(0xFF0E1417)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Card gradient tonal depth
  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF161D1F), Color(0xFF1A2123)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Healthy area chart fill (emerald top → transparent)
  static const LinearGradient healthyChartGradient = LinearGradient(
    colors: [Color(0x334EDEA3), Color(0x004EDEA3)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Primary area chart fill (cyan top → transparent)
  static const LinearGradient primaryChartGradient = LinearGradient(
    colors: [Color(0x3300D1FF), Color(0x0000D1FF)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Warning chart fill
  static const LinearGradient warningChartGradient = LinearGradient(
    colors: [Color(0x33FFB74D), Color(0x00FFB74D)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ── Shadows & Glows ───────────────────────────────────────────────
  /// Per spec: "0px 0px 15px rgba(0,209,255,0.1)" header glow
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: const Color(0xFF00D1FF).withOpacity(0.06),
      blurRadius: 20,
      offset: const Offset(0, 4),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.35),
      blurRadius: 12,
      offset: const Offset(0, 2),
    ),
  ];

  /// Primary cyan glow — buttons, active indicators
  static List<BoxShadow> get primaryGlow => [
    BoxShadow(
      color: primary.withOpacity(0.30),
      blurRadius: 15,
      spreadRadius: 0,
    ),
    BoxShadow(
      color: primary.withOpacity(0.12),
      blurRadius: 30,
      spreadRadius: -4,
    ),
  ];

  /// Critical red glow
  static List<BoxShadow> get criticalGlow => [
    BoxShadow(
      color: error.withOpacity(0.40),
      blurRadius: 12,
      spreadRadius: -2,
    ),
  ];

  /// Healthy emerald glow
  static List<BoxShadow> get successGlow => [
    BoxShadow(
      color: healthy.withOpacity(0.30),
      blurRadius: 12,
      spreadRadius: -2,
    ),
  ];

  /// Warning amber glow
  static List<BoxShadow> get warningGlow => [
    BoxShadow(
      color: warning.withOpacity(0.30),
      blurRadius: 12,
      spreadRadius: -2,
    ),
  ];

  /// Sidebar drop shadow
  static List<BoxShadow> get navyShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.5),
      blurRadius: 40,
      offset: const Offset(10, 0),
    ),
  ];

  /// Modal / dropdown shadow — per spec: "0px 10px 40px rgba(0,0,0,0.5)"
  static List<BoxShadow> get modalShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.5),
      blurRadius: 40,
      offset: const Offset(0, 10),
    ),
  ];

  // ── Convenience: color by health score ───────────────────────────
  static Color healthColor(double score) {
    if (score >= 70) return healthy;
    if (score >= 40) return warning;
    return critical;
  }

  static Color healthBgColor(double score) {
    if (score >= 70) return healthyBg;
    if (score >= 40) return warningBg;
    return criticalBg;
  }

  // ── Chart grid line color (5% white per spec) ────────────────────
  static const Color chartGrid = Color(0x0DFFFFFF);

  // ── Legacy aliases — prevents breaking existing references ───────────
  static const Color accent       = warning;         // amber — used in maintenance/register
  static const LinearGradient navyGradient = backgroundGradient;

}