import 'package:flutter/material.dart';

class BrandTokens {
  static const background = Color(0xFF0B0B12);
  static const surface = Color(0xFF14141D);
  static const surfaceHigh = Color(0xFF1B1B27);
  static const surfaceHighest = Color(0xFF232334);
  static const foreground = Color(0xFFF4F4F5);
  static const mutedForeground = Color(0xFFA1A1AA);
  static const border = Color(0xFF262637);
  static const primary = Color(0xFF8B5CF6);
  static const primaryStrong = Color(0xFF7C3AED);
  static const secondary = Color(0xFF3B82F6);
  static const accent = Color(0xFFEC4899);
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const destructive = Color(0xFFEF4444);

  static const heroGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const warmGradient = LinearGradient(
    colors: [warning, Color(0xFFF97316)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const coolGradient = LinearGradient(
    colors: [Color(0xFF155E75), Color(0xFF1D4ED8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const greenGradient = LinearGradient(
    colors: [Color(0xFF15803D), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
