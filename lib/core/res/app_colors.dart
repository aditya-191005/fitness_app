import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color background = Color(0xFF131313);
  static const Color primaryIndigo = Color(0xFF6366F1);
  static const Color accentGreen = Color(0xFF10B981);
  static const Color cardGrey = Color(0xFF1E1E1E);
  static const Color textMain = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFD1D1D1); // Brighter than before for better contrast
  static const Color textTertiary = Color(0xFFA0A0A0);  // For less important labels, still legible
  static const Color textHint = Color(0xFF6E6E6E);      // For placeholder hints
  static const Color textDisabled = Color(0xFF4D4D4D);  // For disabled elements
  
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryIndigo, Color(0xFF4F46E5)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [accentGreen, Color(0xFF059669)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient meshGradient = LinearGradient(
    colors: [
      Color(0xFF1E1B4B), // Deep indigo
      Color(0xFF131313),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static Color glass(double opacity) => Colors.white.withOpacity(opacity);
}
