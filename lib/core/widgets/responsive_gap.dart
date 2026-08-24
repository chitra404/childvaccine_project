// ============================================================================
// FILE: responsive_gap.dart
// PURPOSE: Drop-in replacements for `SizedBox(height: X)` / `SizedBox(width: X)`
//          that automatically scale through Responsive.w() based on the
//          current device's screen size. Using a tiny dedicated widget
//          (instead of writing `SizedBox(height: Responsive.w(12))` by hand
//          everywhere) keeps every screen file shorter and means if we ever
//          want to tweak the scaling formula, we only touch ONE file.
//
//          USAGE: replace `const SizedBox(height: 12)` with `VGap(12)`,
//          and `const SizedBox(width: 12)` with `HGap(12)`.
// ============================================================================

import 'package:flutter/material.dart';
import '../utils/responsive.dart';

/// Vertical gap - scales its height for the current device.
class VGap extends StatelessWidget {
  final double size;
  const VGap(this.size, {super.key});

  @override
  Widget build(BuildContext context) => SizedBox(height: Responsive.w(size));
}

/// Horizontal gap - scales its width for the current device.
class HGap extends StatelessWidget {
  final double size;
  const HGap(this.size, {super.key});

  @override
  Widget build(BuildContext context) => SizedBox(width: Responsive.w(size));
}
