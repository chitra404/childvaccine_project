// ============================================================================
// FILE: app_text_styles.dart
// PURPOSE: Centralized typography. We use Google Fonts because the app needs
//          to display NEPALI (Devanagari) text correctly along with English
//          numbers/labels. "Noto Sans Devanagari" renders Nepali script
//          cleanly, while "Poppins" is used for English headings/numbers
//          where Nepali text isn't involved (e.g. splash logo "EEC", dates).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import '../utils/responsive.dart';

class AppTextStyles {
  AppTextStyles._();

  // Base Nepali font getter - every text style below builds on this so that
  // Devanagari characters (e.g. "खोप तालिका") always render correctly.
  // `size` is passed through Responsive.sp() so every single text style in
  // the app automatically grows slightly on tablets and shrinks slightly
  // on small phones, without each screen file needing to think about it.
  static TextStyle _nepali({
    required double size,
    required FontWeight weight,
    Color color = AppColors.textDark,
    double? height,
  }) {
    return GoogleFonts.notoSansDevanagari(
      fontSize: Responsive.sp(size),
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  // -------------------- HEADINGS --------------------
  // These are now GETTERS (not static final fields) so they recompute the
  // responsive size every time they're read - a `static final` would have
  // locked in whatever screen size was active the FIRST time the app
  // touched this class, which breaks on rotation or split-screen resize.
  static TextStyle get h1 => _nepali(size: 26, weight: FontWeight.w700);     // Screen titles e.g. "खोप तालिका"
  static TextStyle get h2 => _nepali(size: 20, weight: FontWeight.w700);     // Section headers e.g. "मेरो बच्चाहरू"
  static TextStyle get h3 => _nepali(size: 17, weight: FontWeight.w600);     // Card titles

  // -------------------- BODY --------------------
  static TextStyle get body => _nepali(size: 14, weight: FontWeight.w400, height: 1.4);
  static TextStyle get bodyBold => _nepali(size: 14, weight: FontWeight.w600);
  static TextStyle get caption => _nepali(size: 12, weight: FontWeight.w400, color: AppColors.textGrey);

  // -------------------- BUTTONS --------------------
  static TextStyle get button => _nepali(size: 15, weight: FontWeight.w600, color: AppColors.white);

  // -------------------- BADGES / STATUS CHIPS --------------------
  static TextStyle get chip => _nepali(size: 11, weight: FontWeight.w600);

  // -------------------- NUMBERS / DATES (Poppins reads cleanly for digits) --------------------
  static TextStyle get numberLarge => GoogleFonts.poppins(
        fontSize: Responsive.sp(28),
        fontWeight: FontWeight.w700,
        color: AppColors.primaryBlue,
      );
  static TextStyle get numberSmall => GoogleFonts.poppins(
        fontSize: Responsive.sp(13),
        fontWeight: FontWeight.w500,
        color: AppColors.textGrey,
      );
}
