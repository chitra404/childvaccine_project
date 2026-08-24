// ============================================================================
// FILE: vaccine_record_model.dart
// PURPOSE: Represents ONE vaccine dose for ONE specific child, after the
//          theoretical schedule (vaccine_schedule_data.dart) has been
//          combined with that child's actual date of birth / actual taken
//          dates. This is what the Schedule screen and Notification engine
//          both read from.
//
//          SKIP / RESCHEDULE SUPPORT:
//          A health officer can mark a dose as "skipped" instead of "taken"
//          when the child cannot be vaccinated that visit (sick, stock-out,
//          parent refused, medical contraindication). A skip reason is
//          recorded, and the dose is automatically rescheduled to a new
//          suitable date so it re-appears as upcoming instead of vanishing.
// ============================================================================

import '../core/constants/vaccine_schedule_data.dart';
import '../core/utils/nepal_time.dart';

enum VaccineStatus { completed, dueSoon, overdue, upcoming, skipped }

enum SkipReason { childSick, stockUnavailable, parentRefused, medicalContraindication, other }

String skipReasonLabel(SkipReason reason) {
  switch (reason) {
    case SkipReason.childSick:
      return 'बच्चा बिरामी भएको';
    case SkipReason.stockUnavailable:
      return 'खोप स्टकमा नभएको';
    case SkipReason.parentRefused:
      return 'अभिभावकले अस्वीकार गरेको';
    case SkipReason.medicalContraindication:
      return 'चिकित्सकीय कारण (Contraindication)';
    case SkipReason.other:
      return 'अन्य कारण';
  }
}

// How many days later the dose should be rescheduled to, per reason.
int skipReasonRescheduleDays(SkipReason reason) {
  switch (reason) {
    case SkipReason.childSick:
      return 14;
    case SkipReason.stockUnavailable:
      return 7;
    case SkipReason.parentRefused:
      return 30; // give time before trying again
    case SkipReason.medicalContraindication:
      return 30; // needs doctor review before re-attempt
    case SkipReason.other:
      return 14;
  }
}

SkipReason skipReasonFromString(String? value) {
  switch (value) {
    case 'childSick':
      return SkipReason.childSick;
    case 'stockUnavailable':
      return SkipReason.stockUnavailable;
    case 'parentRefused':
      return SkipReason.parentRefused;
    case 'medicalContraindication':
      return SkipReason.medicalContraindication;
    default:
      return SkipReason.other;
  }
}

class VaccineRecordModel {
  final VaccineDoseInfo doseInfo;   // static info (name, injection site, disease) from the schedule table
  final DateTime scheduledDate;     // calculated date this dose is due (DOB + ageInDays, or recalculated)
  DateTime? takenDate;              // actual date confirmed taken - null until marked complete
  String? sideEffectNote;           // optional feedback text linked to this specific dose
  SkipReason? skipReason;           // set only when the officer skipped this dose
  String? skipNote;                 // free-text detail for "Other" or extra context
  String? healthPostId;             // which post administered / recorded this dose
  bool verifiedByOfficer;           // true once a health officer confirms it (not just parent self-report)

  VaccineRecordModel({
    required this.doseInfo,
    required this.scheduledDate,
    this.takenDate,
    this.sideEffectNote,
    this.skipReason,
    this.skipNote,
    this.healthPostId,
    this.verifiedByOfficer = false,
  });

  // Converts the raw date comparison into one of our visual states.
  //
  // Bug fix: this used to compare a midnight scheduledDate against
  // DateTime.now() WITHOUT zeroing its time-of-day - so a dose due
  // "today" would flip from dueSoon to overdue the moment the clock
  // passed midnight, sometimes hours before the health post even opened.
  // Also now goes through NepalTime so "today" always means today in
  // Nepal even if the device's own clock/timezone is wrong (e.g. a
  // laptop/emulator used for a demo).
  VaccineStatus get status {
    if (takenDate != null) return VaccineStatus.completed;
    if (skipReason != null) return VaccineStatus.skipped;

    final today = NepalTime.today();
    final due = DateTime(scheduledDate.year, scheduledDate.month, scheduledDate.day);
    final daysUntilDue = due.difference(today).inDays;

    if (daysUntilDue < 0) return VaccineStatus.overdue;   // date has passed, not yet taken
    if (daysUntilDue <= 3) return VaccineStatus.dueSoon;  // within the 3-day warning window
    return VaccineStatus.upcoming;
  }

  String get statusKey {
    switch (status) {
      case VaccineStatus.completed:
        return 'completed';
      case VaccineStatus.dueSoon:
        return 'dueSoon';
      case VaccineStatus.overdue:
        return 'overdue';
      case VaccineStatus.upcoming:
        return 'upcoming';
      case VaccineStatus.skipped:
        return 'skipped';
    }
  }

  // Days between TODAY and the scheduled date, ignoring time-of-day so a
  // dose due "today" always reads as 0 regardless of what time it is right
  // now. Positive = still in the future, 0 = today, negative = overdue.
  // Because this is computed from DateTime.now() every time it's read
  // (not stored), it naturally "updates daily" just by reopening the app -
  // no background job needed.
  int get daysFromToday {
    final today = NepalTime.today();
    final due = DateTime(scheduledDate.year, scheduledDate.month, scheduledDate.day);
    return due.difference(today).inDays;
  }

  // Friendly Nepali label built from daysFromToday - this is what the
  // parent's Schedule screen shows INSTEAD OF a plain calendar date.
  String get relativeDayLabelNepali {
    final days = daysFromToday;
    if (days > 0) return '$days दिन पछि';
    if (days == 0) return 'आज';
    return '${-days} दिन ढिलो भयो';
  }

  /// Marks this dose skipped with a reason, and pushes scheduledDate
  /// forward so it becomes "upcoming" again instead of staying overdue
  /// forever. Returns the new scheduled date for convenience.
  DateTime applySkip(SkipReason reason, {String? note, String? byHealthPostId}) {
    skipReason = reason;
    skipNote = note;
    healthPostId = byHealthPostId;
    return DateTime.now().add(Duration(days: skipReasonRescheduleDays(reason)));
  }

  // -------------------- FIRESTORE CONVERSION --------------------
  Map<String, dynamic> toMap() {
    return {
      'doseNumber': doseInfo.doseNumber,
      'scheduledDate': scheduledDate.toIso8601String(),
      'takenDate': takenDate?.toIso8601String(),
      'sideEffectNote': sideEffectNote,
      'skipReason': skipReason == null ? null : skipReason.toString().split('.').last,
      'skipNote': skipNote,
      'healthPostId': healthPostId,
      'verifiedByOfficer': verifiedByOfficer,
    };
  }

  factory VaccineRecordModel.fromMap(Map<String, dynamic> map) {
    final doseInfo = VaccineScheduleData.schedule.firstWhere(
      (d) => d.doseNumber == map['doseNumber'],
    );
    return VaccineRecordModel(
      doseInfo: doseInfo,
      scheduledDate: DateTime.parse(map['scheduledDate'] as String),
      takenDate: map['takenDate'] != null ? DateTime.parse(map['takenDate'] as String) : null,
      sideEffectNote: map['sideEffectNote'] as String?,
      skipReason: map['skipReason'] != null ? skipReasonFromString(map['skipReason'] as String) : null,
      skipNote: map['skipNote'] as String?,
      healthPostId: map['healthPostId'] as String?,
      verifiedByOfficer: map['verifiedByOfficer'] as bool? ?? false,
    );
  }
}
