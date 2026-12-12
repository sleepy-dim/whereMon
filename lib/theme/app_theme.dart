import 'package:flutter/material.dart';

class AppPalette {
  final Color background;
  final Color card;
  final Color text;
  final Color textSecondary;
  final Color border;
  final Color primary;
  final Color success;
  final Color danger;
  final Color chartBg;
  final bool isDark;

  const AppPalette({
    required this.background,
    required this.card,
    required this.text,
    required this.textSecondary,
    required this.border,
    required this.primary,
    required this.success,
    required this.danger,
    required this.chartBg,
    required this.isDark,
  });

  static const dark = AppPalette(
    background: Color(0xFF121212),
    card: Color(0xFF1E1E1E),
    text: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFA0A0A0),
    border: Color(0xFF333333),
    primary: Color(0xFFFFD700),
    success: Color(0xFF4ECDC4),
    danger: Color(0xFFFF6B6B),
    chartBg: Color(0xFF121212),
    isDark: true,
  );

  static const light = AppPalette(
    background: Color(0xFFF2F2F7),
    card: Color(0xFFFFFFFF),
    text: Color(0xFF000000),
    textSecondary: Color(0xFF666666),
    border: Color(0xFFE5E5E5),
    primary: Color(0xFFF5B041),
    success: Color(0xFF38B2AC),
    danger: Color(0xFFE53E3E),
    chartBg: Color(0xFFFFFFFF),
    isDark: false,
  );

  static AppPalette of(String theme) => theme == 'light' ? light : dark;
}

ThemeData buildAppTheme(AppPalette palette) {
  final brightness = palette.isDark ? Brightness.dark : Brightness.light;
  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: palette.background,
    cardColor: palette.card,
    dividerColor: palette.border,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: palette.primary,
      onPrimary: palette.isDark ? Colors.black : Colors.white,
      secondary: palette.success,
      onSecondary: Colors.white,
      error: palette.danger,
      onError: Colors.white,
      surface: palette.card,
      onSurface: palette.text,
    ),
    useMaterial3: true,
  );
}
