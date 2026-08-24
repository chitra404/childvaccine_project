// ============================================================================
// FILE: csv_import_service.dart
// PURPOSE: Bulk-digitizes a health post's existing PAPER vaccination
//          register by importing a .csv OR .xlsx (Excel) export of it.
//          Used by the officer/admin "CSV/Excel बाट डेटा ल्याउनुहोस्" screen.
//
// EXPECTED COLUMNS (header row, exact names, any order - case/space
// insensitive matching):
//   childName, childNameEn, gender, dob, parentName, parentPhone,
//   parentEmail, address, tole, birthRegNo, casteCode, birthPlace,
//   birthHospitalName, ward, municipality, district, province,
//   dose1Date, dose2Date, dose3Date, dose4Date, dose5Date, dose6Date,
//   dose7Date, dose8Date, remarks
//
// Dates (dob, dose1Date..dose8Date) must be YYYY-MM-DD (in Excel, format
// those columns as Text first so Excel doesn't silently reformat them).
// Any other column left blank is simply saved as empty/null on the child -
// it does NOT block the row. Only childName, gender and dob are
// mandatory; a row missing any of those three is skipped entirely
// (reported, not silently dropped) rather than guessed at.
// ============================================================================

import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart' as xls;
import '../../models/child_model.dart';
import '../constants/vaccine_schedule_data.dart';
import 'auth_service.dart';
import '../utils/app_state.dart';

class CsvImportRowResult {
  final int rowNumber;
  final String childName;
  final bool success;
  final String? errorReason;
  CsvImportRowResult({required this.rowNumber, required this.childName, required this.success, this.errorReason});
}

class CsvImportSummary {
  final int totalRows;
  final int imported;
  final int skipped;
  final List<CsvImportRowResult> details;
  CsvImportSummary({required this.totalRows, required this.imported, required this.skipped, required this.details});
}

class CsvImportService {
  CsvImportService._();

  // ---------------- Format-specific parsing -> shared row format ----------------

  /// Parses a .csv file's raw text content into rows.
  static List<List<dynamic>> parseCsvContent(String csvContent) {
    return const CsvToListConverter(eol: '\n').convert(csvContent, shouldParseNumbers: false);
  }

  /// Parses a .xlsx file's raw bytes into rows, using its FIRST sheet.
  /// Cell values are converted to plain strings/nulls so the rest of the
  /// import logic (which was written for CSV) doesn't need to know or
  /// care whether the data came from Excel or CSV.
  static List<List<dynamic>> parseExcelBytes(Uint8List bytes) {
    final workbook = xls.Excel.decodeBytes(bytes);
    if (workbook.tables.isEmpty) return [];

    // Bug fix: workbook.tables[key] can come back null even when the key
    // itself is present in .keys (empty/hidden sheet, or a decode quirk on
    // some Android builds) - the old `!` here crashed with "Null check
    // operator used on a null value" instead of a clear message. Now it
    // tries every sheet in order and uses the first one that actually has
    // rows, instead of blindly trusting the very first key.
    xls.Sheet? sheet;
    for (final key in workbook.tables.keys) {
      final candidate = workbook.tables[key];
      if (candidate != null && candidate.rows.isNotEmpty) {
        sheet = candidate;
        break;
      }
    }
    if (sheet == null) return [];

    final rows = <List<dynamic>>[];
    for (final row in sheet.rows) {
      rows.add(row.map((cell) {
        final v = cell?.value;
        if (v == null) return '';
        // DateCellValue / TimeCellValue etc. from the excel package ->
        // normalize to YYYY-MM-DD so _parseDate() below (shared with CSV)
        // handles it the exact same way regardless of source format.
        if (v is xls.DateCellValue) {
          return '${v.year.toString().padLeft(4, '0')}-${v.month.toString().padLeft(2, '0')}-${v.day.toString().padLeft(2, '0')}';
        }
        return v.toString();
      }).toList());
    }
    return rows;
  }

  /// Reads just the header + row count, without writing anything - used to
  /// show a preview ("X rows found") before the officer commits to the
  /// actual import. Works for either already-parsed CSV or Excel rows.
  static int previewRowCount(List<List<dynamic>> rows) => rows.isEmpty ? 0 : rows.length - 1;

  static String? _clean(String? v) {
    final t = v?.trim();
    return (t == null || t.isEmpty || t.toLowerCase() == 'null' || t == '-') ? null : t;
  }

  static DateTime? _parseDate(String? v) {
    final c = _clean(v);
    if (c == null) return null;
    try {
      return DateTime.parse(c); // expects YYYY-MM-DD
    } catch (_) {
      return null; // unparseable date -> treated as blank, not a hard error
    }
  }

  /// Runs the actual import against already-parsed rows (from either CSV
  /// or Excel - see parseCsvContent/parseExcelBytes above): creates each
  /// child (auto-linking/creating the parent account exactly like the
  /// staff walk-in registration screen - see
  /// AuthService.createOrLinkParentForChild, same free Firebase-only
  /// mechanism, no Cloud Functions/card needed), and marks any doses that
  /// already had a date in the file as taken with that real date.
  static Future<CsvImportSummary> importRows({
    required List<List<dynamic>> rows,
    required String healthPostId,
    required AppState appState,
  }) async {
    if (rows.isEmpty) {
      return CsvImportSummary(totalRows: 0, imported: 0, skipped: 0, details: []);
    }

    final header = rows.first.map((h) => h.toString().trim().toLowerCase().replaceAll(RegExp(r'\s+'), '')).toList();
    int col(String name) => header.indexOf(name.toLowerCase());

    final results = <CsvImportRowResult>[];
    int imported = 0;
    int skipped = 0;

    for (int r = 1; r < rows.length; r++) {
      final row = rows[r];
      // Skip fully-empty trailing rows (common in Excel exports).
      if (row.every((c) => c.toString().trim().isEmpty)) continue;

      String? get(String name) {
        final i = col(name);
        if (i == -1 || i >= row.length) return null;
        return _clean(row[i].toString());
      }

      final childName = get('childName');
      final genderRaw = get('gender')?.toLowerCase();
      final dob = _parseDate(get('dob'));

      // Mandatory fields - skip (not crash) the row if any are missing.
      if (childName == null || (genderRaw != 'male' && genderRaw != 'female') || dob == null) {
        skipped++;
        results.add(CsvImportRowResult(
          rowNumber: r + 1,
          childName: childName ?? '(नाम छैन)',
          success: false,
          errorReason: 'बच्चाको नाम, लिङ्ग वा जन्म मिति छुटेको/गलत छ',
        ));
        continue;
      }
      // Bug fix: `genderRaw != 'male'` doesn't let Dart narrow String? to
      // String (a null value also satisfies that inequality), so the
      // compiler still saw genderRaw as nullable below and refused to pass
      // it into ChildModel.gender / VaccineScheduleData.scheduleFor
      // (both non-nullable String params). This explicit non-null local
      // is guaranteed safe here since the guard above already ruled out
      // anything except literally 'male' or 'female'.
      final String gender = genderRaw!;

      try {
        // Same free-tier auto-link/create-parent logic as the staff
        // walk-in screen - reuses one existing parent account if the
        // phone/email already matches someone, otherwise creates a new
        // one (real email -> free password-reset email; phone-only ->
        // placeholder account, password just isn't emailed to anyone
        // for a bulk import - officer should follow up individually if
        // that parent needs access).
        final parentName = get('parentName') ?? '';
        final parentPhone = get('parentPhone');
        final parentEmail = get('parentEmail');
        String parentId = '';
        if (parentPhone != null || parentEmail != null) {
          final link = await AuthService.createOrLinkParentForChild(
            name: parentName,
            email: parentEmail,
            phone: parentPhone,
          );
          parentId = link.user.uid;
        }

        final child = ChildModel(
          id: '', // AppState.addChild generates the real id
          name: childName,
          nameEn: get('childNameEn') ?? '',
          gender: gender,
          dateOfBirth: dob,
          parentContact: parentPhone ?? '',
          address: get('address') ?? '',
          parentId: parentId,
          healthPostId: healthPostId,
          serviceRegNo: get('birthRegNo') ?? '',
          casteCode: get('casteCode') ?? '',
          parentsName: parentName,
          tole: get('tole') ?? '',
          remarks: get('remarks') ?? '',
          birthPlace: get('birthPlace')?.toLowerCase() == 'hospital' ? 'hospital' : 'home',
          birthHospitalName: get('birthHospitalName'),
        );

        // Bug-6-style already-taken doses: any dose{N}Date column that
        // had a real date becomes that dose's takenDate - blank columns
        // are simply left as upcoming/due, not guessed at.
        final genderSchedule = VaccineScheduleData.scheduleFor(gender);
        final alreadyTakenIndexes = <int>[];
        final alreadyTakenDates = <int, DateTime>{};
        for (int i = 0; i < genderSchedule.length; i++) {
          final doseDate = _parseDate(get('dose${i + 1}date'));
          if (doseDate != null) {
            alreadyTakenIndexes.add(i);
            alreadyTakenDates[i] = doseDate;
          }
        }

        await appState.addChild(
          child,
          alreadyTakenDoseIndexes: alreadyTakenIndexes,
          alreadyTakenDoseDates: alreadyTakenDates,
        );

        imported++;
        results.add(CsvImportRowResult(rowNumber: r + 1, childName: childName, success: true));
      } catch (e) {
        skipped++;
        results.add(CsvImportRowResult(rowNumber: r + 1, childName: childName, success: false, errorReason: e.toString()));
      }
    }

    return CsvImportSummary(totalRows: rows.length - 1, imported: imported, skipped: skipped, details: results);
  }
}
