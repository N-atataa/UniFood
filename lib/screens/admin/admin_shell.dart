import 'package:material_ui/material_ui.dart';

import '../../widgets/role_tutorial.dart';

import 'admin_accounts_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_outlets_screen.dart';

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
      title: 'Administrator dashboard',
      text: 'View an overview of registered users, vendor accounts and campus outlets.',
      tab: 0,
    ),
    (
      target: tourKey('accounts'),
      title: 'Vendor approval',
      text: 'Review pending vendor registrations before approving or rejecting their applications.',
      tab: 1,
    ),
    (
      target: tourKey('accounts'),
      title: 'Account management',
      text: 'Search and filter registered users. Review account information and manage account status when necessary.',
      tab: 1,
    ),
    (
      target: tourKey('outlets'),
      title: 'Outlet management',
      text: 'Review registered campus outlets and manage their visibility to customers. Outlet visibility is separate from its operating status.',
      tab: 2,
    ),
    (
      target: tourKey('profile'),
      title: 'Your account',
      text: 'View your administrator account information, revisit this Quick Guide or log out from your account profile.',
      tab: 2,
    ),
  ];

  @override
  void selectTutorialTab(int tab) {
    if (!mounted || _currentIndex == tab) return;

    setState(() => _currentIndex = tab);
  }

  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      AdminDashboardScreen(
        onReady: tutorialReady,
        onHelp: showTutorial,
        onGoToAccounts: () => setState(() => _currentIndex = 1),
      ),
      AdminAccountsScreen(onHelp: showTutorial),
      AdminOutletsScreen(
        onHelp: showTutorial,
        profileTutorialKey: tourKey('profile'),
      ),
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
        ],
      ),
    );
  }
}
