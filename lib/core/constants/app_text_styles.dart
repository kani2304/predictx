import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// PredictX Design System — Typography Tokens
///
/// Two fonts per spec:
///   • Inter  — headlines, body, data values (max legibility)
///   • Geist  — labels, metadata, monospace IDs (developer-tool precision)
///
/// Usage rule:
///   Numbers / data → fontWeight 700, Inter
///   Labels / caps  → Geist, letterSpacing 0.05em, fontWeight 500
///   Body / prose   → Inter 400
class AppTextStyles {
  AppTextStyles._();

  // ── Font helpers ──────────────────────────────────────────────────
  static TextStyle _inter({
    required double size,
    required FontWeight weight,
    double height = 1.0,
    double letterSpacing = 0,
    Color color = AppColors.textPrimary,
  }) =>
      GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
      );

  static TextStyle _geist({
    required double size,
    required FontWeight weight,
    double height = 1.0,
    double letterSpacing = 0,
    Color color = AppColors.textSecondary,
  }) =>
      GoogleFonts.robotoMono(
        // Geist isn't on Google Fonts; RobotoMono is the closest match
        // for the "developer-tool precision" label aesthetic.
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
      );

  // ── Display — hero numbers, large KPIs ───────────────────────────
  /// 48px / 700 / -0.02em — spec: display-lg
  static TextStyle get displayLarge => _inter(
        size: 48,
        weight: FontWeight.w700,
        height: 56 / 48,
        letterSpacing: -0.02 * 48,
      );

  /// 32px / 700 — scaled display for mobile
  static TextStyle get displayMedium => _inter(
        size: 32,
        weight: FontWeight.w700,
        height: 40 / 32,
        letterSpacing: -0.01 * 32,
      );

  // ── Headline — section titles, screen headers ─────────────────────
  /// 32px / 600 / -0.01em — spec: headline-lg
  static TextStyle get headlineLarge => _inter(
        size: 32,
        weight: FontWeight.w600,
        height: 40 / 32,
        letterSpacing: -0.01 * 32,
      );

  /// 24px / 600 — spec: headline-lg-mobile
  static TextStyle get headlineMedium => _inter(
        size: 24,
        weight: FontWeight.w600,
        height: 32 / 24,
      );

  /// 20px / 600 — sub-section headers
  static TextStyle get headlineSmall => _inter(
        size: 20,
        weight: FontWeight.w600,
        height: 28 / 20,
      );

  // ── Data Focus — sensor values, KPI numbers ───────────────────────
  /// 24px / 700 / +0.02em — spec: data-focus
  /// Use for: health score %, temperature readings, RPM values
  static TextStyle get dataFocus => _inter(
        size: 24,
        weight: FontWeight.w700,
        height: 32 / 24,
        letterSpacing: 0.02 * 24,
      );

  /// 18px / 700 — smaller data values (card metrics)
  static TextStyle get dataSmall => _inter(
        size: 18,
        weight: FontWeight.w700,
        height: 24 / 18,
        letterSpacing: 0.02 * 18,
      );

  /// 14px / 700 — inline metric values
  static TextStyle get dataXSmall => _inter(
        size: 14,
        weight: FontWeight.w700,
        height: 20 / 14,
        letterSpacing: 0.01 * 14,
      );

  // ── Title — card headers, list item titles ────────────────────────
  static TextStyle get titleLarge => _inter(
        size: 16,
        weight: FontWeight.w600,
        height: 24 / 16,
      );

  static TextStyle get titleMedium => _inter(
        size: 14,
        weight: FontWeight.w600,
        height: 20 / 14,
      );

  static TextStyle get titleSmall => _inter(
        size: 13,
        weight: FontWeight.w600,
        height: 18 / 13,
      );

  // ── Body — prose, descriptions ────────────────────────────────────
  /// 16px / 400 — spec: body-md
  static TextStyle get bodyLarge => _inter(
        size: 16,
        weight: FontWeight.w400,
        height: 24 / 16,
      );

  static TextStyle get bodyMedium => _inter(
        size: 14,
        weight: FontWeight.w400,
        height: 20 / 14,
        color: AppColors.textSecondary,
      );

  static TextStyle get bodySmall => _inter(
        size: 13,
        weight: FontWeight.w400,
        height: 18 / 13,
        color: AppColors.textSecondary,
      );

  // ── Label — Geist, small caps, technical metadata ─────────────────
  /// 12px / 500 / +0.05em — spec: label-sm (Geist)
  /// Use for: sensor unit labels, status badges, section caps, timestamps
  static TextStyle get labelSmall => _geist(
        size: 12,
        weight: FontWeight.w500,
        height: 16 / 12,
        letterSpacing: 0.05 * 12,
        color: AppColors.textSecondary,
      );

  /// 11px / 600 / +0.08em — uppercase caps labels
  static TextStyle get labelXSmall => _geist(
        size: 11,
        weight: FontWeight.w600,
        height: 16 / 11,
        letterSpacing: 0.08 * 11,
        color: AppColors.textHint,
      );

  static TextStyle get labelMedium => _geist(
        size: 13,
        weight: FontWeight.w500,
        height: 18 / 13,
        letterSpacing: 0.04 * 13,
        color: AppColors.textSecondary,
      );

  // ── Monospace — IDs, QR codes, machine serials ───────────────────
  static TextStyle get monospace => _geist(
        size: 13,
        weight: FontWeight.w500,
        height: 20 / 13,
        letterSpacing: 0.02 * 13,
        color: AppColors.primaryText,
      );

  static TextStyle get monospaceSmall => _geist(
        size: 11,
        weight: FontWeight.w400,
        height: 16 / 11,
        letterSpacing: 0.02 * 11,
        color: AppColors.textSecondary,
      );

  // ── Sidebar / Nav Rail ────────────────────────────────────────────
  static TextStyle get sidebarItem => _inter(
        size: 14,
        weight: FontWeight.w500,
        height: 20 / 14,
        color: AppColors.sidebarTextMuted,
      );

  static TextStyle get sidebarItemActive => _inter(
        size: 14,
        weight: FontWeight.w600,
        height: 20 / 14,
        color: AppColors.sidebarText,
      );

  static TextStyle get sidebarSection => _geist(
        size: 11,
        weight: FontWeight.w500,
        height: 16 / 11,
        letterSpacing: 0.08 * 11,
        color: AppColors.sidebarTextSection,
      );

  // ── Status Badge / Pill ───────────────────────────────────────────
  static TextStyle get statusBadge => _geist(
        size: 11,
        weight: FontWeight.w700,
        height: 1.2,
        letterSpacing: 0.5,
        color: AppColors.textPrimary,
      );

  // ── Button ────────────────────────────────────────────────────────
  /// Primary button label — Inter 600 14px
  static TextStyle get buttonPrimary => _inter(
        size: 14,
        weight: FontWeight.w600,
        height: 1.0,
        letterSpacing: 0.02 * 14,
        color: AppColors.onPrimary,
      );

  static TextStyle get buttonSecondary => _inter(
        size: 14,
        weight: FontWeight.w600,
        height: 1.0,
        letterSpacing: 0.02 * 14,
        color: AppColors.primaryText,
      );

  // ── Compatibility aliases (referenced by existing screens) ────────
  static TextStyle get labelLarge => _inter(
        size: 14,
        weight: FontWeight.w600,
        height: 20 / 14,
      );
}
