import 'package:flutter/material.dart';

/// Refined, dense institutional typography tokens with tabular figures.
abstract final class AppTextStyles {
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static const TextStyle headlineLarge = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  static const TextStyle titleMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle priceLarge = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    fontFeatures: tabularFigures,
  );

  static const TextStyle priceMedium = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    fontFeatures: tabularFigures,
  );

  static const TextStyle priceSmall = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    fontFeatures: tabularFigures,
  );

  static const TextStyle labelBadge = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );
}
