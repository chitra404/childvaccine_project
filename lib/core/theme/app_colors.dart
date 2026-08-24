// ============================================================================
// FILE: app_colors.dart
// PURPOSE: Single source of truth for every color used in the app.
//          Instead of writing Color(0xFF0B3C5D) everywhere in the UI code,
//          we write AppColors.primaryBlue. This means if the client wants to
//          change the theme later, we only edit THIS file, not 30 screens.
// ============================================================================

import 'package:flutter/material.dart';

class AppColors {
  // Private constructor so nobody can accidentally do "AppColors()" -
  // this class is only ever used as a static holder, never instantiated.
  AppColors._();

  // -------------------- PRIMARY (Trust / Medical) --------------------
  // Used for: AppBars, primary buttons, headers, bottom nav selected state
  static const Color primaryBlue = Color(0xFF0B3C5D); // Deep Nepali Blue
  static const Color skyBlue = Color(0xFF2CA3FA);     // Sky Blue - secondary actions, links, highlights

  // -------------------- ACCENT (Nepali Identity / Alerts) --------------------
  // Used for: due/overdue vaccine badges, delete buttons, urgent banners
  static const Color nepaliRed = Color(0xFFD91E18);   // strong alert / overdue vaccine
  static const Color softRed = Color(0xFFFF6B6B);     // gentle warning, "due soon" chips

  // -------------------- BACKGROUND (Clean UI) --------------------
  static const Color white = Color(0xFFFFFFFF);
  static const Color offWhite = Color(0xFFF5F7FA);    // main scaffold background (not pure white = easier on eyes)

  // -------------------- SUCCESS (Vaccinated status) --------------------
  static const Color successGreen = Color(0xFF2ECC71); // "Completed" / "Taken" status chip + check icons

  // -------------------- HIGHLIGHT (Info / Reminders) --------------------
  static const Color warmYellow = Color(0xFFF4C542);   // notification bell highlight, info banners, "upcoming" badge

  // -------------------- DERIVED / UTILITY SHADES --------------------
  // These aren't part of the original palette but are mathematically derived
  // from it (lighter tints) so cards/borders feel consistent, not random.
  static const Color blueTint = Color(0xFFE8F1F8);     // very light blue for card backgrounds
  static const Color greenTint = Color(0xFFE6F9EE);    // light green for "completed" card backgrounds
  static const Color redTint = Color(0xFFFDEAEA);      // light red for "overdue" card backgrounds
  static const Color yellowTint = Color(0xFFFEF6E0);   // light yellow for "upcoming/reminder" card backgrounds

  static const Color textDark = Color(0xFF1C2B36);     // near-black with a blue tint, used for main body text
  static const Color textGrey = Color(0xFF6B7B85);      // secondary/subtitle text
  static const Color divider = Color(0xFFE1E6EA);      // thin lines separating list items

  // -------------------- SKIPPED (dose skipped by health officer) --------------------
  static const Color skippedGrey = Color(0xFF8B95A1);
  static const Color skippedTint = Color(0xFFEDEFF2);

  // -------------------- STATUS COLOR HELPER --------------------
  // Many screens (schedule list, notifications, dashboard) need to color
  // a vaccine dose by its status. Centralizing this avoids repeating
  // if/else chains across every screen file.
  static Color statusColor(String status) {
    switch (status) {
      case 'completed':
        return successGreen;
      case 'dueSoon':
        return warmYellow;
      case 'overdue':
        return nepaliRed;
      case 'skipped':
        return skippedGrey;
      case 'upcoming':
      default:
        return skyBlue;
    }
  }

  static Color statusTint(String status) {
    switch (status) {
      case 'completed':
        return greenTint;
      case 'dueSoon':
        return yellowTint;
      case 'overdue':
        return redTint;
      case 'skipped':
        return skippedTint;
      case 'upcoming':
      default:
        return blueTint;
    }
  }
}
