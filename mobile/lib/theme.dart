import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SyrianColors {
  static const green = Color(0xFF0B7A3B);
  static const greenDark = Color(0xFF075C2C);
  static const red = Color(0xFFCE1126);
  static const gold = Color(0xFFC9A227);
  static const black = Color(0xFF0A0A0A);
  static const white = Color(0xFFFFFFFF);
  static const bg = Color(0xFFF7F8F6);
  static const text = Color(0xFF141414);
  static const muted = Color(0xFF6B7280);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: SyrianColors.green,
      primary: SyrianColors.green,
      secondary: SyrianColors.gold,
      surface: SyrianColors.white,
      error: SyrianColors.red,
    ),
    scaffoldBackgroundColor: SyrianColors.bg,
    textTheme: GoogleFonts.cairoTextTheme(),
  );
  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: SyrianColors.white,
      foregroundColor: SyrianColors.text,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.cairo(
          fontSize: 18, fontWeight: FontWeight.w700, color: SyrianColors.text),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: SyrianColors.green,
        foregroundColor: SyrianColors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SyrianColors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SyrianColors.green, width: 2),
      ),
    ),
  );
}
