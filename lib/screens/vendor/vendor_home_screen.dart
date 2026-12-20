import 'package:flutter/material.dart';

import 'vendor_dashboard_screen.dart';
import 'vendor_login_screen.dart';
import 'vendor_menu_item_form_screen.dart';
import 'vendor_menu_screen.dart';
import 'vendor_orders_screen.dart';
import 'vendor_outlet_screen.dart';
import 'vendor_store.dart';

/// Main vendor screen: consistent bottom navigation for the four sections.
class VendorHomeScreen extends StatefulWidget {
  const VendorHomeScreen({super.key});

  @override
  State<VendorHomeScreen> createState() => _VendorHomeScreenState();
}

class _VendorHomeScreenState extends State<VendorHomeScreen> {
  static bool _tutorialSeen = false;

  final _store = VendorStore.instance;
  int _index = 0;

  static const _titles = ['Dashboard', 'Menu', 'Orders', 'Outlet'];

  @override
  void initState() {
    super.initState();
    if (!_tutorialSeen) {
      _tutorialSeen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showTutorial();
      });
    }
  }

  void _showTutorial() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quick guide'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _GuideRow(
                icon: Icons.dashboard_outlined,
                text:
                    'Dashboard: open or close your outlet and see incoming orders.',
              ),
              _GuideRow(
                icon: Icons.restaurant_menu,
                text: 'Menu: add dishes, edit them, and mark them sold out.',
              ),
              _GuideRow(
                icon: Icons.receipt_long_outlined,
                text: 'Orders: verify payment, then update the order status.',
              ),
              _GuideRow(
                icon: Icons.storefront_outlined,
                text: 'Outlet: change your details and operating hours.',
              ),
              SizedBox(height: 8),
              Text('Tap the ? icon at any time to see this guide again.'),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  /// Asks before logging out (Error Prevention / User Control).
  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will need to log in again to manage your outlet and orders.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Stay logged in'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    // TODO(backend): sign the vendor out.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const VendorLoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            tooltip: 'Help',
            icon: const Icon(Icons.help_outline),
            onPressed: _showTutorial,
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          VendorDashboardScreen(onGoTo: (i) => setState(() => _index = i)),
          const VendorMenuScreen(),
          const VendorOrdersScreen(),
          const VendorOutletScreen(),
        ],
      ),
      floatingActionButton: _index == 1
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const VendorMenuItemFormScreen(),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add item'),
            )
          : null,
      bottomNavigationBar: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final newCount = _store.newOrderCount;
          return NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Dashboard',
              ),
              const NavigationDestination(
                icon: Icon(Icons.restaurant_menu_outlined),
                selectedIcon: Icon(Icons.restaurant_menu),
                label: 'Menu',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: newCount > 0,
                  label: Text('$newCount'),
                  child: const Icon(Icons.receipt_long_outlined),
                ),
                selectedIcon: const Icon(Icons.receipt_long),
                label: 'Orders',
              ),
              const NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon: Icon(Icons.storefront),
                label: 'Outlet',
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _GuideRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}