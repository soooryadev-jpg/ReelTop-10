import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Colors
  static const Color navyBlue = Color(0xFF000080); // Deep Navy
  static const Color gold = Color(0xFFFFD700);     // Metallic Gold
  static const Color darkSurface = Color(0xFF0A0A2A); // Even darker navy for backgrounds
  
  static ThemeData get navyGoldTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: navyBlue,
      primaryColor: navyBlue,
      colorScheme: const ColorScheme.dark(
        primary: gold,
        secondary: gold,
        surface: darkSurface,
        background: navyBlue,
      ),
      textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme).apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: navyBlue,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(color: gold, fontSize: 24, fontWeight: FontWeight.bold)
      ),
      useMaterial3: true,
    );
  }
}
