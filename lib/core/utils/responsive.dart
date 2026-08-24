// ============================================================================
// FILE: responsive.dart
// PURPOSE: Makes the WHOLE app automatically resize itself based on the
//          actual device it's running on - small phones, normal phones,
//          big phones, and tablets - instead of using fixed pixel numbers
//          that look right on ONE screen size and wrong everywhere else.
//
//          HOW IT WORKS (explain this in defense if asked):
//          We designed every screen against a "reference" phone width of
//          390 logical pixels (this is the width of a common mid-size
//          phone, e.g. iPhone 13 / many Android phones). Every spacing,
//          font size, and icon size in the app is defined as a number
//          "at 390 width", then this class scales that number up or down
//          by the ratio between the REAL device's width and 390.
//
//          Example: a card padding of 16 was designed for a 390-wide
//          screen. On a 320-wide small phone, Responsive.w(16) returns
//          16 * (320/390) = ~13.1 - slightly smaller, so the card doesn't
//          feel cramped. On a 600-wide tablet, it returns 16 * (600/390)
//          = ~24.6 - slightly bigger, so the card doesn't look tiny and
//          lost on a large screen.
//
//          We also CLAMP the scale factor (see _clampedScale) so things
//          don't become absurdly large on huge tablets or absurdly small
//          on tiny phones - text should never become unreadable in either
//          direction.
// ============================================================================

import 'package:flutter/material.dart';

class Responsive {
  Responsive._();

  // The screen width every screen in this app was visually designed against.
  static const double _referenceWidth = 390;

  // Once a context has been registered (see init() below, called once at
  // the top of MaterialApp's builder), every other static method in this
  // class can scale values without each widget needing to pass context
  // around manually.
  static late MediaQueryData _mediaQuery;

  static void init(BuildContext context) {
    _mediaQuery = MediaQuery.of(context);
  }

  static double get screenWidth => _mediaQuery.size.width;
  static double get screenHeight => _mediaQuery.size.height;

  // Returns true for tablets/large foldables (width >= 600 is Android's
  // own official breakpoint for "this is a tablet-class device").
  static bool get isTablet => screenWidth >= 600;

  // The raw width ratio between this device and our reference design width.
  static double get _rawScale => screenWidth / _referenceWidth;

  // Clamps the scale so text/padding never shrinks below 85% (unreadable
  // on tiny phones) or grows beyond 130% (absurdly large on big tablets).
  // This is the key difference between "naive scaling" (which breaks on
  // extreme screen sizes) and proper responsive scaling.
  static double get _clampedScale => _rawScale.clamp(0.85, 1.3);

  /// Scales a width/padding/margin/size value designed at 390px reference.
  /// Use this for: padding, margins, container widths/heights, icon sizes.
  static double w(double value) => value * _clampedScale;

  /// Scales font sizes specifically - uses a gentler scale curve than w()
  /// because text that's "too big" is more visually jarring than spacing
  /// that's slightly off. We blend 70% of the clamped scale with 30% of
  /// "no change" so font sizes move more conservatively than raw spacing.
  static double sp(double value) {
    final fontScale = 0.7 * _clampedScale + 0.3 * 1.0;
    return value * fontScale;
  }

  /// For the small set of values that should NEVER scale (e.g. a 1px
  /// divider line should always be 1px, not 1.3px on a tablet).
  static double fixed(double value) => value;

  /// Returns different values depending on whether we're on a tablet or
  /// phone - used sparingly, for layout DECISIONS (like switching a
  /// horizontal list to a grid) rather than simple size scaling.
  static T deviceValue<T>({required T phone, required T tablet}) {
    return isTablet ? tablet : phone;
  }

  /// How many columns a grid (like the children list, or schedule cards)
  /// should use based on available width. Phones get 1, small tablets get
  /// 2, large tablets/landscape get 3 - keeps cards from stretching too
  /// wide and looking awkward on bigger screens.
  static int gridColumns() {
    if (screenWidth >= 900) return 3;
    if (screenWidth >= 600) return 2;
    return 1;
  }
}
