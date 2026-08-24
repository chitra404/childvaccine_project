// ============================================================================
// FILE: responsive_content.dart
// PURPOSE: On a phone, content correctly fills the whole screen width. On a
//          TABLET, letting a single-column form/list stretch edge-to-edge
//          looks broken - lines of text become uncomfortably long, and
//          buttons stretch to a width which looks the same as on the phone
//          but at a comically larger ratio. This widget caps the maximum
//          content width on large screens and centers it, while doing
//          NOTHING (zero-cost passthrough) on normal phone-sized screens.
//
//          USAGE: wrap the main scrollable content of a screen's body with
//          ResponsiveContent(child: ...) - typically just inside Scaffold's
//          body, around the SingleChildScrollView/ListView/Column.
// ============================================================================

import 'package:flutter/material.dart';
import '../utils/responsive.dart';

class ResponsiveContent extends StatelessWidget {
  final Widget child;

  // Most form-style screens (Login, Register, Add Child, Feedback) read
  // best capped around 560px wide even on a huge tablet - roughly the
  // width of a comfortable reading column. Dashboard-style screens that
  // use grids/cards can pass a larger cap if they want to show more
  // columns side-by-side instead of just adding empty margins.
  final double maxWidth;

  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth = 560,
  });

  @override
  Widget build(BuildContext context) {
    // On phones, screenWidth is already below maxWidth, so this Center +
    // ConstrainedBox combo is effectively a no-op visually - the child
    // just renders at full width exactly like before. The cap only
    // actually kicks in once Responsive.screenWidth exceeds maxWidth,
    // i.e. on tablets and large foldables.
    if (!Responsive.isTablet) return child;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
