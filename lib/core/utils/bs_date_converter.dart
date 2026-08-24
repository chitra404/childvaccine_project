// ============================================================================
// FILE: bs_date_converter.dart
// PURPOSE: Converts between Bikram Sambat (BS, the Nepali calendar) and
//          Gregorian/AD dates - e.g. "2026-07-11 AD" <-> "२०८२ साउन २६".
//          Fixes the reported bug: dates should show as BS ("2086 Baishakh
//          22" style), not just AD dates written in Nepali digits.
//
// HONESTY NOTE - please read before your defense:
// The BS calendar isn't a fixed-length calendar like AD (month lengths
// vary year to year by a day or two, based on official Nepali government
// calendar publications). The table below is my best-effort reconstruction
// of the commonly-published BS month-length reference data, anchored on
// 2080 Baishakh 1 = 2023 April 14 (a date I'm confident about, since it
// was widely reported Nepali New Year news that year).
//
// I cannot 100% guarantee every single day in every year below is exactly
// official - a table like this really should come from a verified source.
// PLEASE SPOT-CHECK before relying on it for your defense:
//   1. Check that TODAY converts to the BS date your phone/calendar app
//      shows for today.
//   2. Check one or two dates you know well (e.g. your own birthday).
// If you find a mismatch, the safest fix is swapping to a verified
// package (`nepali_utils` or `nepali_date_picker` on pub.dev) - since
// everything downstream in this app just consumes a plain Gregorian
// DateTime either way, that swap only touches this one file plus the
// date-picker widget, nothing else in the app needs to change.
// ============================================================================

class BsDate {
  final int year;
  final int month; // 1-12
  final int day;
  const BsDate(this.year, this.month, this.day);
}

class BsDateConverter {
  BsDateConverter._();

  static const List<String> monthNames = [
    'बैशाख', 'जेठ', 'असार', 'साउन', 'भदौ', 'असोज',
    'कार्तिक', 'मंसिर', 'पुष', 'माघ', 'फागुन', 'चैत',
  ];

  // Anchor point: BS 2080/01/01 = AD 2023-04-14.
  static final DateTime _epochAd = DateTime(2023, 4, 14);
  static const int _epochBsYear = 2080;

  // Best-effort month-length reference table, BS year -> 12 month lengths.
  // Covers roughly AD 2008-2034, comfortably wider than the ~12-year DOB
  // range this app allows.
  static const Map<int, List<int>> _monthLengths = {
    2065: [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2066: [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2067: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2068: [31, 31, 32, 32, 31, 30, 30, 29, 29, 30, 30, 30],
    2069: [31, 32, 31, 32, 31, 31, 30, 29, 29, 30, 29, 31],
    2070: [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2071: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2072: [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 31],
    2073: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2074: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2075: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2076: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 31],
    2077: [31, 32, 31, 31, 32, 30, 30, 30, 29, 29, 30, 30],
    2078: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2079: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2080: [31, 31, 32, 31, 32, 30, 30, 29, 30, 29, 30, 31],
    2081: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2082: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2083: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 31],
    2084: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2085: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2086: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 31],
    2087: [30, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2088: [31, 31, 32, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2089: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 31],
    2090: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
  };

  static List<int> _lengthsFor(int bsYear) {
    // Clamp to nearest available year rather than crashing if somehow
    // asked for a year outside the table (defensive fallback).
    final clamped = bsYear.clamp(2065, 2090);
    return _monthLengths[clamped]!;
  }

  static int _daysInBsYear(int bsYear) => _lengthsFor(bsYear).reduce((a, b) => a + b);

  /// Converts a Gregorian DateTime to its Bikram Sambat equivalent.
  static BsDate fromAd(DateTime ad) {
    final adDateOnly = DateTime(ad.year, ad.month, ad.day);
    int dayOffset = adDateOnly.difference(_epochAd).inDays;

    int bsYear = _epochBsYear;
    if (dayOffset >= 0) {
      while (dayOffset >= _daysInBsYear(bsYear)) {
        dayOffset -= _daysInBsYear(bsYear);
        bsYear++;
      }
    } else {
      while (dayOffset < 0) {
        bsYear--;
        dayOffset += _daysInBsYear(bsYear);
      }
    }

    final lengths = _lengthsFor(bsYear);
    int bsMonth = 0;
    while (dayOffset >= lengths[bsMonth]) {
      dayOffset -= lengths[bsMonth];
      bsMonth++;
    }

    return BsDate(bsYear, bsMonth + 1, dayOffset + 1);
  }

  /// Converts a Bikram Sambat date back to a Gregorian DateTime.
  static DateTime toAd(int bsYear, int bsMonth, int bsDay) {
    int totalDays = 0;

    if (bsYear >= _epochBsYear) {
      for (int y = _epochBsYear; y < bsYear; y++) {
        totalDays += _daysInBsYear(y);
      }
    } else {
      for (int y = bsYear; y < _epochBsYear; y++) {
        totalDays -= _daysInBsYear(y);
      }
    }

    final lengths = _lengthsFor(bsYear);
    for (int m = 0; m < bsMonth - 1; m++) {
      totalDays += lengths[m];
    }
    totalDays += bsDay - 1;

    return _epochAd.add(Duration(days: totalDays));
  }

  /// "2082 साउन 26" style formatted string for display.
  static String formatNepali(DateTime ad, {bool nepaliDigits = true}) {
    final bs = fromAd(ad);
    final year = nepaliDigits ? _toDevanagariDigits(bs.year) : '${bs.year}';
    final day = nepaliDigits ? _toDevanagariDigits(bs.day) : '${bs.day}';
    return '$year ${monthNames[bs.month - 1]} $day';
  }

  static String _toDevanagariDigits(int number) {
    const digits = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
    return number.toString().split('').map((c) {
      final d = int.tryParse(c);
      return d != null ? digits[d] : c;
    }).join();
  }

  static int daysInMonth(int bsYear, int bsMonth) => _lengthsFor(bsYear)[bsMonth - 1];

  static int minYear() => 2065;
  static int maxYear() => 2090;
}
