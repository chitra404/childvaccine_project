// ============================================================================
// FILE: schedule_calculator.dart
// PURPOSE: This is the "brain" of the auto-scheduling feature.
//
//          UPDATED RULE (per client feedback): every dose's scheduledDate is
//          PERMANENTLY anchored to the child's Date of Birth
//          (scheduledDate = DOB + ageInDays) and NEVER changes just because
//          a dose was confirmed/taken late or early. Marking a dose "taken"
//          only records WHEN it was actually given (takenDate) - it does
//          NOT shift any other dose's due date. This matches the real
//          national schedule: a "6 week" vaccine is due when the child
//          turns 6 weeks old, not 6 weeks after some other visit happened.
//
//          The ONLY thing that ever moves a scheduledDate is a Health
//          Officer explicitly SKIPPING a dose with a reason - see
//          AppState.markDoseSkipped / VaccineRecordModel.applySkip.
// ============================================================================

import '../constants/vaccine_schedule_data.dart';
import '../../models/vaccine_record_model.dart';
import 'nepal_time.dart';

class ScheduleCalculator {
  ScheduleCalculator._();

  /// Builds the initial full list of VaccineRecordModel for a newly added
  /// child, purely from their date of birth and the static national
  /// schedule table.
  ///
  /// [gender] filters out doses that don't apply to that child - currently
  /// only HPV (पटक ८) is female-only, per the national programme. Pass
  /// 'male' or 'female'.
  static List<VaccineRecordModel> generateScheduleFromDOB(DateTime dob, {String gender = 'female'}) {
    return VaccineScheduleData.scheduleFor(gender).map((dose) {
      final scheduledDate = dob.add(Duration(days: dose.ageInDays));
      return VaccineRecordModel(
        doseInfo: dose,
        scheduledDate: scheduledDate,
      );
    }).toList();
  }

  /// Returns the SINGLE next upcoming/overdue dose for a child - this is
  /// what gets shown on the Home dashboard card ("आउँदो खोप").
  static VaccineRecordModel? getNextDose(List<VaccineRecordModel> schedule) {
    final pending = schedule.where((r) => r.takenDate == null && r.skipReason == null).toList();
    if (pending.isEmpty) return null;
    pending.sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
    return pending.first;
  }

  /// Notification trigger windows used by NotificationService:
  ///   - 7 days before due date  -> first reminder (once)
  ///   - 3 days before due date  -> second reminder (once)
  ///   - on the due date itself, at ~1-2 PM -> confirmation prompt
  /// This helper just answers "what reminder (if any) applies right now?"
  /// In the real app this would run inside a background task / Cloud
  /// Function that checks all children daily.
  static String? getReminderTypeForToday(DateTime scheduledDate) {
    final today = NepalTime.today();
    final daysLeft = scheduledDate.difference(
      DateTime(today.year, today.month, today.day),
    ).inDays;

    if (daysLeft == 7) return 'reminder_7_day';
    if (daysLeft == 3) return 'reminder_3_day';
    if (daysLeft == 0) return 'confirm_today'; // fired around 1-2 PM by the scheduler
    return null;
  }
}
