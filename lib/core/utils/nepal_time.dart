// ============================================================================
// FILE: nepal_time.dart
// PURPOSE: "Today" for due/overdue vaccine calculations must always mean
//          today in Nepal (Asia/Kathmandu, UTC+5:45), NOT whatever
//          timezone the phone/emulator/laptop happens to be set to.
//          Nepal has no daylight-saving time, so a plain fixed +5:45
//          offset is correct year-round - no need to pull in the full
//          `timezone` package just for this one country.
//
//          Previously (per project history) this mismatch bit the app on
//          the *server* side, when a Cloud Function computing "today"
//          defaulted to UTC. That server has since been removed (Firebase
//          free Spark plan only, no Cloud Functions), but the same bug
//          class can still happen on-device if a phone's system clock/
//          timezone is wrong (common on emulators, or a laptop used for a
//          defense demo) - so every "is this due today" check in the app
//          now goes through here instead of raw DateTime.now().
// ============================================================================

class NepalTime {
  NepalTime._();

  static const Duration _nptOffset = Duration(hours: 5, minutes: 45);

  /// The current instant, expressed as Nepal wall-clock time. Safe to
  /// compare with other NepalTime.now() results or with dates already
  /// anchored to a child's DOB (which are naive local dates, effectively
  /// timezone-less calendar dates - see schedule_calculator.dart).
  static DateTime now() => DateTime.now().toUtc().add(_nptOffset);

  /// Today's date in Nepal, with the time-of-day zeroed out - use this for
  /// "is X due today / how many days until X" comparisons so a dose due
  /// at any time on the correct Nepali calendar day counts, regardless of
  /// what hour it currently is.
  static DateTime today() {
    final n = now();
    return DateTime(n.year, n.month, n.day);
  }

  /// True if [date] falls on today's Nepali calendar day.
  static bool isToday(DateTime date) {
    final t = today();
    return date.year == t.year && date.month == t.month && date.day == t.day;
  }
}
