// ============================================================================
// FILE: search_child_by_code_screen.dart
// PURPOSE: Lets a Health Officer or Admin type a child's short ID code and
//          find them system-wide - NOT limited to the officer's own
//          assigned health post. This is what makes "child visits a
//          different health post than their home one" work: the found
//          child's doses can still be marked taken/skipped, recorded
//          against THIS officer's own health post for that specific dose.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/app_state.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/responsive_gap.dart';
import '../../core/widgets/responsive_content.dart';
import '../../models/child_model.dart';
import '../../models/user_model.dart';
import 'register_detail_view_screen.dart';
import '../health_officer/children/officer_child_detail_screen.dart';

class SearchChildByCodeScreen extends StatefulWidget {
  const SearchChildByCodeScreen({super.key});

  @override
  State<SearchChildByCodeScreen> createState() => _SearchChildByCodeScreenState();
}

class _SearchChildByCodeScreenState extends State<SearchChildByCodeScreen> {
  final _codeController = TextEditingController();
  List<ChildModel> _results = [];
  bool _isSearching = false;
  bool _searched = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  bool get _isNumericQuery => RegExp(r'^[0-9]+$').hasMatch(_codeController.text.trim());

  Future<void> _search() async {
    final query = _codeController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _searched = false;
      _results = [];
    });

    final appState = context.read<AppState>();
    // Pure digits -> treat as the 6-digit code (exact match, at most one
    // result). Anything else -> partial name search (Nepali or English,
    // e.g. "ram" or "राम" matches "Ram Thapa" / "राम थापा"), can return
    // several children.
    final results = _isNumericQuery
        ? [await appState.findChildByCode(query)].whereType<ChildModel>().toList()
        : await appState.searchChildrenByNameSystemWide(query);

    if (!mounted) return;
    setState(() {
      _isSearching = false;
      _searched = true;
      _results = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isOfficer = context.read<AppState>().userRole == UserRole.healthOfficer;
    final officerHealthPostId = context.read<AppState>().currentUser?.healthPostId;

    return Scaffold(
      appBar: AppBar(title: const Text('ID द्वारा बच्चा खोज्नुहोस्')),
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(Responsive.w(20)),
          child: ResponsiveContent(
            maxWidth: 600,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'बच्चाको नाम (जस्तै: राम) वा दर्ता गर्दा दिइएको ६-अंकको खोप ID हाल्नुहोस् - यसले जुनसुकै खोप केन्द्रबाट बच्चा फेला पार्न मद्दत गर्छ, आफ्नो केन्द्रमा मात्र सीमित हुँदैन।',
                  style: AppTextStyles.caption,
                ),
                VGap(16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeController,
                        decoration: const InputDecoration(hintText: 'नाम वा ID, जस्तै: Ram वा 482913', filled: true, fillColor: AppColors.white),
                        onSubmitted: (_) => _search(),
                      ),
                    ),
                    HGap(10),
                    ElevatedButton(
                      onPressed: _isSearching ? null : _search,
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryBlue, padding: EdgeInsets.symmetric(vertical: Responsive.w(18), horizontal: Responsive.w(18))),
                      child: _isSearching
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.search_rounded, color: Colors.white),
                    ),
                  ],
                ),
                VGap(24),

                if (_searched && _results.isEmpty)
                  Center(
                    child: Text('यो सँग मिल्ने बच्चा फेला परेन', style: AppTextStyles.body.copyWith(color: AppColors.textGrey)),
                  ),

                ..._results.map((child) => Padding(
                      padding: EdgeInsets.only(bottom: Responsive.w(12)),
                      child: _FoundChildCard(
                        child: child,
                        isOfficer: isOfficer,
                        officerHealthPostId: officerHealthPostId,
                      ),
                    )),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class _FoundChildCard extends StatelessWidget {
  final ChildModel child;
  final bool isOfficer;
  final String? officerHealthPostId;

  const _FoundChildCard({required this.child, required this.isOfficer, required this.officerHealthPostId});

  @override
  Widget build(BuildContext context) {
    final isGirl = child.gender == 'female';
    final isVisitingFromElsewhere = child.healthPostId != null && child.healthPostId != officerHealthPostId;

    return Container(
      padding: EdgeInsets.all(Responsive.w(16)),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(Responsive.w(14)),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: Responsive.w(24),
                backgroundColor: isGirl ? AppColors.softRed.withOpacity(0.15) : AppColors.skyBlue.withOpacity(0.15),
                child: Text(
                  child.name.isNotEmpty ? child.name[0].toUpperCase() : '?',
                  style: AppTextStyles.h3.copyWith(color: isGirl ? AppColors.nepaliRed : AppColors.primaryBlue),
                ),
              ),
              HGap(14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(child.name, style: AppTextStyles.h3),
                    Text(child.ageLabelNepali, style: AppTextStyles.caption),
                  ],
                ),
              ),
            ],
          ),
          if (isVisitingFromElsewhere) ...[
            VGap(10),
            Container(
              padding: EdgeInsets.all(Responsive.w(10)),
              decoration: BoxDecoration(color: AppColors.yellowTint, borderRadius: BorderRadius.circular(Responsive.w(8))),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: Responsive.w(16), color: AppColors.warmYellow),
                  HGap(6),
                  Expanded(
                    child: Text(
                      'यो बच्चाको गृह खोप केन्द्र फरक हो - यहाँ लगाइने खोप यही केन्द्रको नाममा रेकर्ड हुनेछ।',
                      style: AppTextStyles.caption,
                    ),
                  ),
                ],
              ),
            ),
          ],
          VGap(14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RegisterDetailViewScreen(child: child))),
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: const Text('पूर्ण रेकर्ड'),
                ),
              ),
              if (isOfficer) ...[
                HGap(10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OfficerChildDetailScreen(child: child))),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.successGreen),
                    icon: const Icon(Icons.vaccines_rounded, size: 18, color: Colors.white),
                    label: const Text('खोप लगाउनुहोस्'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
