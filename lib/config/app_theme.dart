
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // --- New Semantic Palette ---
  
  // Brand: Golden Amber
  static const Color brandPrimary = Color(0xFFFFB300); // Rich Amber
  static const Color brandSecondary = Color(0xFF0F172A); // Deep Navy
  static const Color brandAccent = Color(0xFFFFD54F); // Lighter Amber

  // Backgrounds & Surfaces
  static const Color lightBackground = Color(0xFFF1F5F9); // Slate 100 (Darkened for contrast)
  static const Color lightSurface = Color(0xFFFFFFFF); // White
  
  static const Color darkBackground = Color(0xFF0F172A); // Slate 900
  static const Color darkSurface = Color(0xFF1E293B); // Slate 800

  // Text
  static const Color lightForeground = Color(0xFF0F172A); // Slate 900
  static const Color darkForeground = Color(0xFFF8FAFC); // Slate 50
  
  static const Color textSecondaryLight = Color(0xFF64748B); // Slate 500
  static const Color textSecondaryDark = Color(0xFF94A3B8); // Slate 400

  // Semantic Status
  static const Color error = Color(0xFFEF4444); // Red 500
  static const Color success = Color(0xFF22C55E); // Green 500
  static const Color warning = Color(0xFFF59E0B); // Amber 500

  // --- Legacy Mappings (Deprecated) ---
  // Mapping old specific colors to new palette for compatibility during refactor
  static const Color sun50 = Color(0xFFFFFBEB);
  static const Color sun100 = Color(0xFFFEF3C7);
  static const Color sun400 = brandPrimary;
  static const Color sun500 = brandPrimary; 
  static const Color sun900 = Color(0xFF78350F);

  static const Color citrus50 = Color(0xFFFFF7ED); 
  static const Color citrus100 = Color(0xFFFFEDD5);
  static const Color citrus400 = brandPrimary;
  static const Color citrus500 = brandPrimary;
  static const Color citrus600 = Color(0xFFEA580C);
  static const Color citrus900 = Color(0xFF7C2D12);

  static const Color lightCard = lightSurface;
  static const Color darkCard = darkSurface;
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: AppColors.brandPrimary,
      scaffoldBackgroundColor: AppColors.lightBackground,
      cardColor: AppColors.lightSurface,
      dividerColor: Colors.grey[300],
      cardTheme: CardThemeData(
        color: AppColors.lightSurface,
        elevation: 1.5,
        shadowColor: Colors.black.withOpacity(0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.black.withOpacity(0.05), width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      ),
      colorScheme: const ColorScheme.light(
        primary: AppColors.brandPrimary,
        secondary: AppColors.brandSecondary,
        surface: AppColors.lightSurface,
        background: AppColors.lightBackground,
        onBackground: AppColors.lightForeground,
        onSurface: AppColors.lightForeground,
        error: AppColors.error,
      ),
      textTheme: GoogleFonts.interTextTheme().copyWith(
        displayLarge: GoogleFonts.outfit(
          color: AppColors.lightForeground,
          fontWeight: FontWeight.bold,
        ),
        displayMedium: GoogleFonts.outfit(
          color: AppColors.lightForeground,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: GoogleFonts.outfit(
          color: AppColors.lightForeground,
          fontWeight: FontWeight.bold,
        ),
      ),
      useMaterial3: true,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.lightForeground),
        titleTextStyle: TextStyle(color: AppColors.lightForeground, fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: AppColors.brandPrimary,
      scaffoldBackgroundColor: AppColors.darkBackground,
      cardColor: AppColors.darkSurface,
      dividerColor: Colors.white10,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.brandPrimary,
        secondary: AppColors.brandAccent,
        surface: AppColors.darkSurface,
        background: AppColors.darkBackground,
        onBackground: AppColors.darkForeground,
        onSurface: AppColors.darkForeground,
        error: AppColors.error,
      ),
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge: GoogleFonts.outfit(
          color: AppColors.darkForeground,
          fontWeight: FontWeight.bold,
        ),
        displayMedium: GoogleFonts.outfit(
          color: AppColors.darkForeground,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: GoogleFonts.outfit(
          color: AppColors.darkForeground,
          fontWeight: FontWeight.bold,
        ),
        bodyMedium: const TextStyle(color: AppColors.darkForeground),
      ),
      useMaterial3: true,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.darkForeground),
        titleTextStyle: TextStyle(color: AppColors.darkForeground, fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }
}
