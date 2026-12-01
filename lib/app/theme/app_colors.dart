import 'package:flutter/material.dart';

/// Semantic color palette for 021 Trade (light and dark modes).
abstract final class AppColors {
  // Brand & Accent
  static const Color primaryNavy = Color(0xFF0F172A);
  static const Color accentBlue = Color(0xFF2563EB);
  static const Color accentBlueLight = Color(0xFF3B82F6);

  // Market Semantic Colors
  static const Color profitGreen = Color(0xFF16A34A);
  static const Color profitGreenDark = Color(0xFF22C55E);
  static const Color profitFlashLight = Color(0x3316A34A);
  static const Color profitFlashDark = Color(0x3322C55E);

  static const Color lossRed = Color(0xFFDC2626);
  static const Color lossRedDark = Color(0xFFEF4444);
  static const Color lossFlashLight = Color(0x33DC2626);
  static const Color lossFlashDark = Color(0x33EF4444);

  // Light Surface & Text
  static const Color lightScaffold = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);

  // Dark Surface & Text
  static const Color darkScaffold = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkBorder = Color(0xFF1F2937);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  // Status
  static const Color warningAmber = Color(0xFFD97706);
}
