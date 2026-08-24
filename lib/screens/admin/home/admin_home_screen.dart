// ============================================================================
// FILE: admin_home_screen.dart
// PURPOSE: Main "shell" screen for a logged-in Admin (super-user). Holds a
//          BottomNavigationBar with 4 tabs: Dashboard, Health Posts (create
//          vaccination centers), Users (create/manage Health Officer and
//          Admin accounts), Reports.
// ============================================================================

import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import 'admin_dashboard_tab.dart';
import '../health_posts/manage_health_posts_screen.dart';
import '../users/manage_users_screen.dart';
import '../reports/reports_screen.dart';
import '../profile/admin_profile_tab.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _tabs = const [
    AdminDashboardTab(),
    ManageHealthPostsScreen(embedded: true),
    ManageUsersScreen(embedded: true),
    ReportsScreen(embedded: true),
    AdminProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      body: IndexedStack(index: _currentIndex, children: _tabs),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.nepaliRed,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'ड्यासबोर्ड'),
          BottomNavigationBarItem(icon: Icon(Icons.local_hospital_rounded), label: 'केन्द्रहरू'),
          BottomNavigationBarItem(icon: Icon(Icons.group_rounded), label: 'प्रयोगकर्ता'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'रिपोर्ट'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'प्रोफाइल'),
        ],
      ),
    );
  }
}
