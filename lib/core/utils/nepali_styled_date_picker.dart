// ============================================================================
// FILE: nepali_styled_date_picker.dart
// PURPOSE: A genuine Bikram Sambat (BS) calendar date picker - e.g.
//          "२०८२ साउन २६" - instead of the English/Gregorian date picker.
//          Internally converts to/from a plain Gregorian DateTime (via
//          bs_date_converter.dart) so every other part of the app
//          (schedule math, Firestore storage, etc.) is untouched - it just
//          keeps consuming normal DateTime like before.
//
// See bs_date_converter.dart's header comment for the honesty note about
// verifying the BS conversion table before relying on it for your defense.
// ============================================================================

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'bs_date_converter.dart';
import 'responsive.dart';

/// Shows a BS (Bikram Sambat) date picker bottom sheet and returns the
/// picked date as a Gregorian DateTime (or null if cancelled).
/// `firstDate`/`lastDate`/`initialDate` are all still plain Gregorian
/// DateTimes - conversion to/from BS happens invisibly inside this picker.
Future<DateTime?> pickNepaliStyleDate(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (context) => _BsDatePickerSheet(initialDate: initialDate, firstDate: firstDate, lastDate: lastDate),
  );
}

class _BsDatePickerSheet extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  const _BsDatePickerSheet({required this.initialDate, required this.firstDate, required this.lastDate});

  @override
  State<_BsDatePickerSheet> createState() => _BsDatePickerSheetState();
}

class _BsDatePickerSheetState extends State<_BsDatePickerSheet> {
  late int _bsYear;
  late int _bsMonth; // 1-12
  late int _bsDay;

  late FixedExtentScrollController _yearController;
  late FixedExtentScrollController _monthController;
  late FixedExtentScrollController _dayController;

  List<int> get _years => List.generate(BsDateConverter.maxYear() - BsDateConverter.minYear() + 1, (i) => BsDateConverter.minYear() + i);

  @override
  void initState() {
    super.initState();
    final initialBs = BsDateConverter.fromAd(widget.initialDate);
    _bsYear = initialBs.year;
    _bsMonth = initialBs.month;
    _bsDay = initialBs.day;

    _yearController = FixedExtentScrollController(initialItem: _years.indexOf(_bsYear));
    _monthController = FixedExtentScrollController(initialItem: _bsMonth - 1);
    _dayController = FixedExtentScrollController(initialItem: _bsDay - 1);
  }

  @override
  void dispose() {
    _yearController.dispose();
    _monthController.dispose();
    _dayController.dispose();
    super.dispose();
  }

  void _clampDay() {
    final maxDay = BsDateConverter.daysInMonth(_bsYear, _bsMonth);
    if (_bsDay > maxDay) {
      setState(() => _bsDay = maxDay);
      _dayController.jumpToItem(_bsDay - 1);
    }
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int itemCount,
    required String Function(int index) label,
    required ValueChanged<int> onChanged,
  }) {
    return Expanded(
      child: ListWheelScrollView.useDelegate(
        controller: controller,
        itemExtent: Responsive.w(44),
        diameterRatio: 1.4,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: onChanged,
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: itemCount,
          builder: (context, index) => Center(child: Text(label(index), style: AppTextStyles.bodyBold)),
        ),
      ),
    );
  }

  String _devanagari(int number) {
    const digits = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
    return number.toString().split('').map((c) {
      final d = int.tryParse(c);
      return d != null ? digits[d] : c;
    }).join();
  }

  @override
  Widget build(BuildContext context) {
    final maxDay = BsDateConverter.daysInMonth(_bsYear, _bsMonth);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(Responsive.w(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('जन्म मिति छान्नुहोस् (वि.सं.)', style: AppTextStyles.h3),
            SizedBox(height: Responsive.w(12)),
            SizedBox(
              height: Responsive.w(180),
              child: Row(
                children: [
                  _wheel(
                    controller: _yearController,
                    itemCount: _years.length,
                    label: (i) => _devanagari(_years[i]),
                    onChanged: (i) {
                      _bsYear = _years[i];
                      _clampDay();
                    },
                  ),
                  _wheel(
                    controller: _monthController,
                    itemCount: 12,
                    label: (i) => BsDateConverter.monthNames[i],
                    onChanged: (i) {
                      _bsMonth = i + 1;
                      _clampDay();
                    },
                  ),
                  _wheel(
                    controller: _dayController,
                    itemCount: maxDay,
                    label: (i) => _devanagari(i + 1),
                    onChanged: (i) => setState(() => _bsDay = i + 1),
                  ),
                ],
              ),
            ),
            SizedBox(height: Responsive.w(16)),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('रद्द गर्नुहोस्'),
                  ),
                ),
                SizedBox(width: Responsive.w(12)),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryBlue),
                    onPressed: () {
                      final adDate = BsDateConverter.toAd(_bsYear, _bsMonth, _bsDay);
                      final clamped = adDate.isBefore(widget.firstDate)
                          ? widget.firstDate
                          : (adDate.isAfter(widget.lastDate) ? widget.lastDate : adDate);
                      Navigator.pop(context, clamped);
                    },
                    child: const Text('ठिक छ'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
