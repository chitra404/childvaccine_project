// ============================================================================
// FILE: register_vaccine_map.dart
// PURPOSE: The official Nepal health-post paper register lists vaccines
//          individually (DPT-HepB-Hib dose 1/2/3, OPV dose 1/2/3, etc.),
//          while this app's schedule (vaccine_schedule_data.dart) groups
//          them by VISIT ("पटक १"-"पटक ८", since several vaccines are
//          given together on the same visit). This file is the bridge
//          between the two views: it lists every register row in the
//          exact official order, each pointing at which पटक's takenDate
//          it should read/display - see register_detail_view_screen.dart
//          and bulk_import_screen.dart, which both use this mapping.
// ============================================================================

class RegisterVaccineRow {
  final String label;       // exact name as printed on the official register
  final String? doseNumber; // which पटक (visit) this reads takenDate from - null if this app doesn't track it separately

  const RegisterVaccineRow({required this.label, required this.doseNumber});
}

class RegisterVaccineMap {
  RegisterVaccineMap._();

  static const List<RegisterVaccineRow> rows = [
    RegisterVaccineRow(label: 'बि.सि.जि (BCG)', doseNumber: '१'),
    RegisterVaccineRow(label: 'डी.पि.टि/हेप बि/हिब (१)', doseNumber: '२'),
    RegisterVaccineRow(label: 'डी.पि.टि/हेप बि/हिब (२)', doseNumber: '३'),
    RegisterVaccineRow(label: 'डी.पि.टि/हेप बि/हिब (३)', doseNumber: '४'),
    RegisterVaccineRow(label: 'पोलियो OPV (१)', doseNumber: '२'),
    RegisterVaccineRow(label: 'पोलियो OPV (२)', doseNumber: '३'),
    RegisterVaccineRow(label: 'पोलियो OPV (३)', doseNumber: '४'),
    RegisterVaccineRow(label: 'पि.सि.भि PCV (१)', doseNumber: '२'),
    RegisterVaccineRow(label: 'पि.सि.भि PCV (२)', doseNumber: '३'),
    RegisterVaccineRow(label: 'पि.सि.भि PCV (३)', doseNumber: '५'),
    RegisterVaccineRow(label: 'रोटा (१)', doseNumber: '२'),
    RegisterVaccineRow(label: 'रोटा (२)', doseNumber: '३'),
    RegisterVaccineRow(label: 'एफ.आई.पि.भि FIPV (१)', doseNumber: '४'),
    RegisterVaccineRow(label: 'एफ.आई.पि.भि FIPV (२)', doseNumber: '५'),
    RegisterVaccineRow(label: 'दादुरा/रुबेला पहिलो (९ महिना)', doseNumber: '५'),
    RegisterVaccineRow(label: 'दादुरा/रुबेला दोश्रो (१५ महिना)', doseNumber: '७'),
    RegisterVaccineRow(label: 'जे.ई. (१२ महिना)', doseNumber: '६'),
    RegisterVaccineRow(label: 'टाईफाईड (TCV)', doseNumber: '७'),
    RegisterVaccineRow(label: 'एच.पी.भी HPV (१)', doseNumber: '८'),
    // The official register also has an HPV(२) column; this app's national
    // schedule only models a single HPV visit, so a 2nd dose isn't tracked
    // separately - shown as "लागू छैन" (not applicable) in the detail view.
    RegisterVaccineRow(label: 'एच.पी.भी HPV (२)', doseNumber: null),
  ];
}
