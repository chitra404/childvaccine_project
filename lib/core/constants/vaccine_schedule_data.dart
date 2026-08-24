// ============================================================================
// FILE: vaccine_schedule_data.dart
// PURPOSE: This file hard-codes Nepal's National Immunization Programme
//          schedule (the "राष्ट्रिय खोप तालिका" poster the client supplied).
//          Each entry = one "पटक" (visit/dose). The app uses "ageInDays"
//          (age from birth) to calculate WHEN each dose becomes due for a
//          specific child, based on that child's date of birth.
//
//          HOW THE AUTO-SCHEDULING WORKS (explain this in defense):
//          1. Parent enters child's Date of Birth (DOB) when adding a child.
//          2. For every vaccine in this list, we calculate:
//                 dueDate = DOB + ageInDays
//          3. The notification engine (see notification_service.dart) checks
//             "today" against each dueDate to decide whether to fire a
//             7-day-before reminder, 3-day-before reminder, or same-day
//             confirmation prompt.
//          4. Once a parent ticks "confirm taken", that actual date is saved,
//             and (for multi-dose vaccines like Penta) the NEXT dose's timer
//             restarts counting from the actual taken date instead of the
//             theoretical schedule - matching the client's requirement:
//             "vaccine should be given to child 7 days later than when
//             previous vaccine was taken".
// ============================================================================

class VaccineDoseInfo {
  final String doseNumber;     // पटक/भेट number, e.g. "१", "२"
  final String ageLabel;       // human-readable age in Nepali, e.g. "६ हप्तामा"
  final int ageInDays;         // same age converted to days from birth, used for date math
  final String vaccineName;    // कुन खोप
  final String injectionSite;  // सुई लगाउने स्थान र माध्यम
  final String protectsAgainst; // कुन रोगबाट बचाउँछ
  final String genderRestriction; // 'all' | 'female' | 'male' - who this dose applies to

  const VaccineDoseInfo({
    required this.doseNumber,
    required this.ageLabel,
    required this.ageInDays,
    required this.vaccineName,
    required this.injectionSite,
    required this.protectsAgainst,
    this.genderRestriction = 'all',
  });
}

class VaccineScheduleData {
  VaccineScheduleData._();

  // NOTE: The pregnant-mother row (गर्भवती महिला / TD vaccine) from the
  // poster is intentionally excluded here because this system tracks CHILD
  // vaccination from birth, per the project's defined Scope (1.4) and
  // Objective (1.3) in the proposal. Only birth (पटक १) onward is modeled.
  static const List<VaccineDoseInfo> schedule = [
    VaccineDoseInfo(
      doseNumber: '१',
      ageLabel: 'जन्मने बित्तिकै (सकेसम्म छिटो)',
      ageInDays: 0,
      vaccineName: 'बि.सि.जी. (BCG)',
      injectionSite: 'दायाँ पाखुराको माथिल्लो भाग छालाभित्र (Intradermal)',
      protectsAgainst: 'क्षयरोग (Tuberculosis)',
    ),
    VaccineDoseInfo(
      doseNumber: '२',
      ageLabel: '६ हप्तामा',
      ageInDays: 42, // 6 weeks
      vaccineName: 'रोटा (पहिलो मात्रा), पोलियो (पहिलो मात्रा), पि.सि.भी (पहिलो मात्रा), डि.पि.टी. हेप-बी हिब (पहिलो मात्रा)',
      injectionSite: 'मुखमा (गालाको भित्री भागमा), दायाँ तिघ्राको बिच बाहिरी भाग मासुमा (Intramuscular), बायाँ तिघ्राको बिच बाहिरी भाग मासुमा (Intramuscular)',
      protectsAgainst: 'रोटा भाइरसबाट हुने भाडापखाला, पोलियो, निमोनिया (न्युमोकोकल रोगहरु), ह्याुगुते रोग, लहरे खोकी, धनुष्टंकार, हेपाटाइटिस-बी, हेमोफिलस इन्फ्लुएन्जा-बी',
    ),
    VaccineDoseInfo(
      doseNumber: '३',
      ageLabel: '१० हप्तामा',
      ageInDays: 70, // 10 weeks
      vaccineName: 'रोटा (दोश्रो मात्रा), पोलियो (दोश्रो मात्रा), पि.सि.भी (दोश्रो मात्रा), डि.पि.टी. हेप-बी हिब (दोश्रो मात्रा)',
      injectionSite: 'मुखमा (गालाको भित्री भागमा), दायाँ तिघ्राको बिच बाहिरी भाग मासुमा (Intramuscular), बायाँ तिघ्राको बिच बाहिरी भाग मासुमा (Intramuscular)',
      protectsAgainst: 'रोटा भाइरसबाट हुने भाडापखाला, पोलियो, निमोनिया (न्युमोकोकल रोगहरु), ह्याुगुते रोग, लहरे खोकी, धनुष्टंकार, हेपाटाइटिस-बी, हेमोफिलस इन्फ्लुएन्जा-बी',
    ),
    VaccineDoseInfo(
      doseNumber: '४',
      ageLabel: '१४ हप्तामा',
      ageInDays: 98, // 14 weeks
      vaccineName: 'पोलियो (तेश्रो मात्रा), एफ.आइ.पि.भी, डि.पि.टी. हेप-बी हिब (तेश्रो मात्रा)',
      injectionSite: 'मुखमा दुइ थोपा, दायाँ पाखुराको माथिल्लो भाग छालाभित्र (Intradermal), बायाँ तिघ्राको बिच बाहिरी भाग मासुमा (Intramuscular)',
      protectsAgainst: 'पोलियो, ह्याुगुते रोग, लहरे खोकी, धनुष्टंकार, हेपाटाइटिस-बी, हेमोफिलस इन्फ्लुएन्जा-बी',
    ),
    VaccineDoseInfo(
      doseNumber: '५',
      ageLabel: '९ महिनामा',
      ageInDays: 270, // 9 months
      vaccineName: 'एफ.आइ.पि.भी, दादुरा-रुबेला (पहिलो मात्रा), पि.सि.भी (तेश्रो मात्रा)',
      injectionSite: 'दायाँ पाखुराको माथिल्लो भाग छालाभित्र (Intradermal), बायाँ पाखुराको माथिल्लो भाग छाला र मासु बीच (Subcutaneous), दायाँ तिघ्राको बिच बाहिरी भाग मासुमा (Intramuscular)',
      protectsAgainst: 'पोलियो, दादुरा र रुबेला, निमोनिया (न्युमोकोकल रोगहरु)',
    ),
    VaccineDoseInfo(
      doseNumber: '६',
      ageLabel: '१२ महिनामा',
      ageInDays: 365, // 12 months
      vaccineName: 'जापानिज इन्सेफलाइटिस',
      injectionSite: 'दायाँ तिघ्राको माथिल्लो बाहिरी भाग छाला र मासु बीच (Subcutaneous)',
      protectsAgainst: 'जापानिज इन्सेफलाइटिस',
    ),
    VaccineDoseInfo(
      doseNumber: '७',
      ageLabel: '१५ महिनामा',
      ageInDays: 456, // 15 months
      vaccineName: 'दादुरा-रुबेला (दोश्रो मात्रा), टाइफाइड',
      injectionSite: 'बायाँ पाखुराको माथिल्लो भाग छाला र मासु बिच (Subcutaneous), बायाँ तिघ्राको बिच बाहिरी भाग मासुमा (Intramuscular)',
      protectsAgainst: 'दादुरा र रुबेला, टाइफाइड',
    ),
    VaccineDoseInfo(
      doseNumber: '८',
      ageLabel: 'कक्षा ६ की छात्रा / विद्यालय नजाने १० वर्षकी किशोरी',
      ageInDays: 3650, // ~10 years - placed last, school-age dose
      vaccineName: 'एच.पि.भी (HPV)',
      injectionSite: 'बायाँ पाखुराको बिच बाहिरी भाग मासुमा (Intramuscular)',
      protectsAgainst: 'पाठेघरको मुखको क्यान्सर',
      genderRestriction: 'female', // HPV (cervical cancer vaccine) applies to girls only
    ),
  ];

  /// Returns the schedule filtered for a specific child's gender - e.g. a
  /// male child's list excludes the HPV dose entirely instead of showing a
  /// vaccine that doesn't apply to him.
  static List<VaccineDoseInfo> scheduleFor(String gender) {
    return schedule.where((d) => d.genderRestriction == 'all' || d.genderRestriction == gender).toList();
  }
}
