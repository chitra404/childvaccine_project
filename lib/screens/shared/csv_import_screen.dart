// ============================================================================
// FILE: csv_import_screen.dart
// PURPOSE: Officer/Admin screen to bulk-digitize a health post's existing
//          paper vaccination register from a .csv OR .xlsx (Excel) file.
//          See csv_import_service.dart for the exact expected column format.
// ============================================================================

import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/app_state.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/responsive_gap.dart';
import '../../core/widgets/responsive_content.dart';
import '../../core/services/csv_import_service.dart';

class CsvImportScreen extends StatefulWidget {
  final String healthPostId;
  const CsvImportScreen({super.key, required this.healthPostId});

  @override
  State<CsvImportScreen> createState() => _CsvImportScreenState();
}

class _CsvImportScreenState extends State<CsvImportScreen> {
  String? _fileName;
  List<List<dynamic>>? _rows;
  int? _previewRowCount;
  bool _isImporting = false;
  bool _isReadingFile = false;
  CsvImportSummary? _summary;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx', 'xls'],
      withData: true, // needed on web/some Android versions to get bytes directly
    );
    if (result == null || result.files.isEmpty) return;

    setState(() => _isReadingFile = true);
    try {
      final picked = result.files.first;
      // Bug fix: picked.extension can come back null on some Android file
      // providers (Google Drive, certain file managers via SAF) even
      // though the file clearly has one - fall back to reading it off the
      // file name itself so an .xlsx never gets misrouted through the
      // plain-text CSV parser (which would silently produce garbage
      // instead of a clear error).
      String ext = (picked.extension ?? '').toLowerCase();
      if (ext.isEmpty && picked.name.contains('.')) {
        ext = picked.name.split('.').last.toLowerCase();
      }

      Uint8List? bytes = picked.bytes;
      if (bytes == null && !kIsWeb && picked.path != null) {
        bytes = await File(picked.path!).readAsBytes();
      }
      if (bytes == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('फाइल पढ्न सकिएन')));
        return;
      }

      final rows = (ext == 'xlsx' || ext == 'xls')
          ? CsvImportService.parseExcelBytes(bytes)
          : CsvImportService.parseCsvContent(String.fromCharCodes(bytes));

      setState(() {
        _fileName = picked.name;
        _rows = rows;
        _previewRowCount = CsvImportService.previewRowCount(rows);
        _summary = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('फाइल पढ्न सकिएन: $e'), backgroundColor: AppColors.nepaliRed),
      );
    } finally {
      if (mounted) setState(() => _isReadingFile = false);
    }
  }

  Future<void> _runImport() async {
    if (_rows == null) return;
    setState(() => _isImporting = true);
    try {
      final summary = await CsvImportService.importRows(
        rows: _rows!,
        healthPostId: widget.healthPostId,
        appState: context.read<AppState>(),
      );
      if (!mounted) return;
      setState(() => _summary = summary);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('आयात असफल भयो: $e'), backgroundColor: AppColors.nepaliRed),
      );
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CSV/Excel बाट डेटा ल्याउनुहोस् (डिजिटाइजेसन)')),
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.w(20)),
          child: ResponsiveContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(Responsive.w(14)),
                  decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('.csv वा .xlsx (Excel) - दुवै मिल्छ। Header row आवश्यक:', style: AppTextStyles.bodyBold),
                      VGap(6),
                      Text(
                        'childName, childNameEn, gender(male/female), dob(YYYY-MM-DD), '
                        'parentName, parentPhone, parentEmail, address, tole, birthRegNo, '
                        'casteCode, birthPlace(home/hospital), birthHospitalName, ward, '
                        'municipality, district, province, dose1Date..dose8Date(YYYY-MM-DD), remarks',
                        style: AppTextStyles.caption,
                      ),
                      VGap(6),
                      Text(
                        'खाली भएको column मा त्यो जानकारी null/खाली नै सेभ हुन्छ - error आउँदैन। '
                        'तर childName, gender, र dob अनिवार्य छ - यी तीन मध्ये कुनै एक छुटेमा त्यो लाइन skip हुन्छ। '
                        'Excel मा मिति भएको column हरू Text format मा राख्नुहोस्, नत्र Excel ले मिति फेरबदल गर्न सक्छ।',
                        style: AppTextStyles.caption.copyWith(color: AppColors.primaryBlue),
                      ),
                    ],
                  ),
                ),
                VGap(20),
                OutlinedButton.icon(
                  onPressed: (_isImporting || _isReadingFile) ? null : _pickFile,
                  icon: _isReadingFile
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.upload_file_rounded),
                  label: Text(_fileName ?? '.csv वा .xlsx फाइल छान्नुहोस्'),
                ),
                if (_previewRowCount != null) ...[
                  VGap(10),
                  Text('$_previewRowCount लाइनहरू फेला परे।', style: AppTextStyles.bodyBold),
                ],
                VGap(20),
                if (_rows != null)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isImporting ? null : _runImport,
                      icon: _isImporting
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.cloud_upload_rounded, color: Colors.white),
                      label: Text(_isImporting ? 'आयात हुँदैछ...' : 'आयात सुरु गर्नुहोस्'),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.nepaliRed, foregroundColor: Colors.white, padding: EdgeInsets.symmetric(vertical: Responsive.w(14))),
                    ),
                  ),
                if (_summary != null) ...[
                  VGap(24),
                  const Divider(),
                  VGap(12),
                  Text('परिणाम', style: AppTextStyles.h3),
                  VGap(8),
                  Text('कुल लाइन: ${_summary!.totalRows}', style: AppTextStyles.body),
                  Text('सफलतापूर्वक थपियो: ${_summary!.imported}', style: AppTextStyles.bodyBold.copyWith(color: AppColors.successGreen)),
                  Text('Skip भयो: ${_summary!.skipped}', style: AppTextStyles.bodyBold.copyWith(color: AppColors.nepaliRed)),
                  if (_summary!.skipped > 0) ...[
                    VGap(12),
                    Text('Skip भएका लाइनहरू:', style: AppTextStyles.bodyBold),
                    ..._summary!.details.where((d) => !d.success).map(
                          (d) => Padding(
                            padding: EdgeInsets.symmetric(vertical: Responsive.w(4)),
                            child: Text('लाइन ${d.rowNumber} (${d.childName}): ${d.errorReason}', style: AppTextStyles.caption),
                          ),
                        ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
