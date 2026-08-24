// ============================================================================
// FILE: app_theme.dart
// PURPOSE: Builds the Flutter ThemeData object from our color + text style
//          files. This is now a METHOD (AppTheme.build()) instead of a
//          static field, called fresh inside MaterialApp's `builder` every
//          time the screen size changes (rotation, split-screen, foldable).
//          A static field would have been computed ONCE, the very first
//          time anything touched this class - locking in whatever font
//          sizes were correct for the FIRST device/orientation only, and
//          never updating after that. Building it as a method instead
//          means every AppBar title, button label, and input field always
//          reflects the CURRENT screen size.
// ============================================================================

import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';
import '../utils/responsive.dart';

class AppTheme {
  AppTheme._();

  static ThemeData build() => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.offWhite,
    primaryColor: AppColors.primaryBlue,

    // Color scheme drives default colors for many built-in widgets
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primaryBlue,
      primary: AppColors.primaryBlue,
      secondary: AppColors.skyBlue,
      error: AppColors.nepaliRed,
      surface: AppColors.white,
    ),

    // ---------------- AppBar (top header bar on every screen) ----------------
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.primaryBlue,
      foregroundColor: AppColors.white,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: AppTextStyles.h2.copyWith(color: AppColors.white),
      iconTheme: const IconThemeData(color: AppColors.white),
    ),

    // ---------------- Elevated buttons (main action buttons) ----------------
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: AppColors.white,
        textStyle: AppTextStyles.button,
        padding: EdgeInsets.symmetric(vertical: Responsive.w(14), horizontal: Responsive.w(20)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Responsive.w(12))),
        elevation: 0,
      ),
    ),

    // ---------------- Outlined buttons (secondary actions) ----------------
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primaryBlue,
        side: const BorderSide(color: AppColors.primaryBlue, width: 1.4),
        padding: EdgeInsets.symmetric(vertical: Responsive.w(14), horizontal: Responsive.w(20)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Responsive.w(12))),
        textStyle: AppTextStyles.button.copyWith(color: AppColors.primaryBlue),
      ),
    ),

    // ---------------- Input fields (used in Register/Login/Add Child forms) ----------------
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: Responsive.w(16), vertical: Responsive.w(14)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Responsive.w(12)),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Responsive.w(12)),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Responsive.w(12)),
        borderSide: const BorderSide(color: AppColors.skyBlue, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Responsive.w(12)),
        borderSide: const BorderSide(color: AppColors.nepaliRed, width: 1.4),
      ),
      labelStyle: AppTextStyles.body.copyWith(color: AppColors.textGrey),
      hintStyle: AppTextStyles.body.copyWith(color: AppColors.textGrey.withOpacity(0.6)),
    ),

    // ---------------- Cards (vaccine cards, child cards, dashboard tiles) ----------------
    cardTheme: CardThemeData(
      color: AppColors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Responsive.w(16)),
        side: const BorderSide(color: AppColors.divider, width: 1),
      ),
    ),

    // ---------------- Bottom navigation (Parent: Home/Schedule/Map/Profile) ----------------
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: AppColors.white,
      selectedItemColor: AppColors.primaryBlue,
      unselectedItemColor: AppColors.textGrey,
      selectedLabelStyle: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
      unselectedLabelStyle: AppTextStyles.caption,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),

    dividerColor: AppColors.divider,
    fontFamily: 'NotoSansDevanagari', // fallback hint; actual fonts applied via google_fonts per-widget
  );
}
