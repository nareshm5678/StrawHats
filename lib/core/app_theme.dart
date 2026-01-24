import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const _ink = Color(0xFF0A0E1A);
  static const _primary = Color(0xFF006A66);
  static const _secondary = Color(0xFFFF4757);
  static const _tertiary = Color(0xFFFFD93D);
  static const _accent = Color(0xFF6C5CE7);
  static const _surface = Color(0xFFF8F9FA);
  static const _surfaceVariant = Color(0xFFE8F4F8);
  static const _outline = Color(0xFFD1E7DD);
  static const _primaryContainer = Color(0xFFB2F2EA);
  static const _secondaryContainer = Color(0xFFFFE0E6);
  static const _tertiaryContainer = Color(0xFFFFF3CD);
  static const _accentContainer = Color(0xFFE3D4FF);
  static const _shadow = Color(0x1A000000);
  static const _success = Color(0xFF00B894);
  static const _warning = Color(0xFFFDCB6E);
  static const _error = Color(0xFFE17055);

  static ThemeData get lightTheme {
    final colorScheme = const ColorScheme.light(
      primary: _primary,
      onPrimary: Colors.white,
      secondary: _secondary,
      onSecondary: Colors.white,
      tertiary: _tertiary,
      onTertiary: _ink,
      surface: _surface,
      onSurface: _ink,
      surfaceVariant: _surfaceVariant,
      onSurfaceVariant: _ink,
      outline: _outline,
      primaryContainer: _primaryContainer,
      onPrimaryContainer: _ink,
      secondaryContainer: _secondaryContainer,
      onSecondaryContainer: _ink,
      tertiaryContainer: _tertiaryContainer,
      onTertiaryContainer: _ink,
      error: _error,
      onError: Colors.white,
      background: _surface,
      onBackground: _ink,
      shadow: _shadow,
    );

    final base = ThemeData.light(useMaterial3: true).copyWith(
      colorScheme: colorScheme,
    );

    final textTheme = GoogleFonts.interTextTheme(base.textTheme).copyWith(
      headlineLarge: GoogleFonts.spaceGrotesk(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        color: _ink,
        letterSpacing: -0.5,
      ),
      headlineMedium: GoogleFonts.spaceGrotesk(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: _ink,
        letterSpacing: -0.25,
      ),
      titleLarge: GoogleFonts.spaceGrotesk(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: _ink,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: _ink,
      ),
      bodyLarge: GoogleFonts.inter(fontSize: 16, color: _ink, height: 1.5),
      bodyMedium: GoogleFonts.inter(fontSize: 14, color: _ink, height: 1.5),
      labelLarge: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: _ink,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: _surface,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: _surface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(color: _ink),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _surface,
        indicatorColor: _primaryContainer,
        labelTextStyle: MaterialStateProperty.resolveWith(
          (states) => textTheme.labelLarge?.copyWith(
            color: states.contains(MaterialState.selected)
                ? _primary
                : _ink.withOpacity(0.7),
          ),
        ),
        iconTheme: MaterialStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(MaterialState.selected)
                ? _primary
                : _ink.withOpacity(0.7),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _primary, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2,
        shadowColor: _shadow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: _surfaceVariant,
        selectedColor: _primaryContainer,
        labelStyle: textTheme.labelLarge,
        secondaryLabelStyle: textTheme.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 0,
          shadowColor: Colors.transparent,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _primary,
          side: BorderSide(color: _primary, width: 1.5),
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: _secondary,
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: _secondary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: _ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 8,
      ),
      dividerTheme: DividerThemeData(color: _outline.withOpacity(0.6)),
    );
  }
}
