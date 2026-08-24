// ============================================================================
// FILE: parent_home_screen.dart
// PURPOSE: This is the main "shell" screen for a logged-in parent. It holds
//          a BottomNavigationBar with 4 tabs (Home, Schedule, Map, Profile)
//          and swaps the body content based on which tab is selected. This
//          is the standard pattern for "mainly Android app" multi-tab UIs.
// ============================================================================

import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import 'home_dashboard_tab.dart';
import '../schedule/schedule_tab.dart';
import '../map/map_tab.dart';
import '../profile/profile_tab.dart';

class ParentHomeScreen extends StatefulWidget {
  const ParentHomeScreen({super.key});

  @override
  State<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends State<ParentHomeScreen> {
  int _currentIndex = 0;

  // Each tab is its own widget file (kept separate so each screen file
  // stays short and focused - easier to explain individually in defense).
  final List<Widget> _tabs = const [
    HomeDashboardTab(),
    ScheduleTab(),
    MapTab(),
    ProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      // IndexedStack keeps all 4 tab states alive in memory instead of
      // rebuilding them every time you switch tabs (smoother UX).
      body: IndexedStack(index: _currentIndex, children: _tabs),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'गृह'),
          BottomNavigationBarItem(icon: Icon(Icons.vaccines_rounded), label: 'तालिका'),
          BottomNavigationBarItem(icon: Icon(Icons.map_rounded), label: 'नक्सा'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'प्रोफाइल'),
        ],
      ),
    );
  }
}
