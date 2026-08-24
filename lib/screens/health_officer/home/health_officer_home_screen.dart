// ============================================================================
// FILE: health_officer_home_screen.dart
// PURPOSE: Main "shell" screen for a logged-in Health Officer. Holds a
//          BottomNavigationBar with 4 tabs: Dashboard, Inventory (own post's
//          vaccine stock), Children (search + mark taken/skipped), Profile.
// ============================================================================

import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import 'officer_dashboard_tab.dart';
import '../inventory/inventory_screen.dart';
import '../children/officer_children_tab.dart';
import '../profile/officer_profile_tab.dart';

class HealthOfficerHomeScreen extends StatefulWidget {
  const HealthOfficerHomeScreen({super.key});

  @override
  State<HealthOfficerHomeScreen> createState() => _HealthOfficerHomeScreenState();
}

class _HealthOfficerHomeScreenState extends State<HealthOfficerHomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _tabs = const [
    OfficerDashboardTab(),
    InventoryScreen(embedded: true),
    OfficerChildrenTab(),
    OfficerProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      body: IndexedStack(index: _currentIndex, children: _tabs),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.successGreen,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'ड्यासबोर्ड'),
          BottomNavigationBarItem(icon: Icon(Icons.inventory_2_rounded), label: 'इन्भेन्टरी'),
          BottomNavigationBarItem(icon: Icon(Icons.child_care_rounded), label: 'बच्चाहरू'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'प्रोफाइल'),
        ],
      ),
    );
  }
}
