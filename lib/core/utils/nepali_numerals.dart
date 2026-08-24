// ============================================================================
// FILE: nepali_numerals.dart
// PURPOSE: Converts Arabic digits (0-9) to Devanagari/Nepali digits (०-९)
//          and back. Used by the Nepali-styled date picker and anywhere
//          else a number needs to display in Nepali script.
// ============================================================================

class NepaliNumerals {
  NepaliNumerals._();

  static const List<String> _devanagariDigits = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];

  /// "2026" -> "२०२६"
  static String toDevanagari(int number) {
    return number.toString().split('').map((ch) {
      final digit = int.tryParse(ch);
      return digit != null ? _devanagariDigits[digit] : ch;
    }).join();
  }

  /// "२०२६" -> 2026 (used if we ever need to parse Nepali-numeral input back)
  static int? fromDevanagari(String text) {
    final buffer = StringBuffer();
    for (final ch in text.split('')) {
      final idx = _devanagariDigits.indexOf(ch);
      if (idx != -1) {
        buffer.write(idx.toString());
      } else if (RegExp(r'[0-9]').hasMatch(ch)) {
        buffer.write(ch);
      }
    }
    return int.tryParse(buffer.toString());
  }
}
