import 'package:flutter/material.dart';

class AppTheme {
  static const blue = Color(0xFF1b84e0);
  static const blueSoft = Color(0xFFE8F0FE);
  static const bg = Color(0xFFF3F6FB);
  static const line = Color(0xFFDCE3EE);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(seedColor: blue).copyWith(
      primary: blue,
      onPrimary: Colors.white,
      surface: Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      appBarTheme: const AppBarTheme(backgroundColor: blue, foregroundColor: Colors.white, elevation: 0),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }
}
