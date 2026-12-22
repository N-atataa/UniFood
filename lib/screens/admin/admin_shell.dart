import 'package:material_ui/material_ui.dart';

import '../../widgets/role_tutorial.dart';

import 'admin_accounts_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_outlets_screen.dart';
import 'admin_profile_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, this.tutorialUid});
  final String? tutorialUid;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> with RoleTutorial<AdminShell> {
  @override
  String? get tutorialUid => widget.tutorialUid;
  @override
  String get tutorialRole => 'admin';
  @override
  List<TourStep> get tutorialSteps => [
    (
      target: tourKey('dashboard'),
      title: 'Dashboard',
      text: 'Review campus account and outlet totals on the dashboard.',
    ),
    (
      target: tourKey('accounts'),
      title: 'Vendor approval',
      text: 'Open a pending vendor in Accounts to review the registration before approving or rejecting it.',
    ),
    (
      target: tourKey('accounts'),
      title: 'Account management',
      text: 'Use Accounts to search and filter users and inspect their account status.',
    ),
    (
      target: tourKey('outlets'),
      title: 'Outlet visibility',
      text: 'Use Outlets to review which outlets customers can see. Visibility is separate from the vendor’s open or closed status.',
    ),
  ];
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      AdminDashboardScreen(
        onReady: tutorialReady,
        onHelp: showTutorial,
        onGoToAccounts: () => setState(() => _currentIndex = 1),
      ),
      const AdminAccountsScreen(),
      const AdminOutletsScreen(),
      AdminProfileScreen(),
    ];

    return Scaffold(
      body: tabs[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
            key: tourKey('dashboard'),
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Accounts',
            key: tourKey('accounts'),
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Outlets',
            key: tourKey('outlets'),
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
