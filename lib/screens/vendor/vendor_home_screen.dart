import 'package:material_ui/material_ui.dart';
import '../../widgets/role_tutorial.dart';

import 'vendor_dashboard_screen.dart';
import '../../services/auth_service.dart';
import 'vendor_theme.dart';
import 'vendor_menu_item_form_screen.dart';
import 'vendor_menu_screen.dart';
import 'vendor_orders_screen.dart';
import 'vendor_outlet_screen.dart';
import 'vendor_store.dart';
import '../../widgets/unifood_logo.dart';

/// Main vendor screen: consistent bottom navigation for the four sections.
class VendorHomeScreen extends StatefulWidget {
  const VendorHomeScreen({super.key, this.tutorialUid});
  final String? tutorialUid;

  @override
  State<VendorHomeScreen> createState() => _VendorHomeScreenState();
}

class _VendorHomeScreenState extends State<VendorHomeScreen> with RoleTutorial<VendorHomeScreen> {
  @override
  String? get tutorialUid => widget.tutorialUid;
  @override
  String get tutorialRole => 'vendor';
  @override
  List<TourStep> get tutorialSteps => [
    (target: tourKey('dashboard'), title: 'Dashboard', text: 'Review incoming orders and deliberately open or close your outlet from the dashboard.'),
    (target: tourKey('outlet'), title: 'Outlet profile', text: 'Open Outlet to view or edit your profile and hours. Saving profile details does not change operating status.'),
    (target: tourKey('menu'), title: 'Menu management', text: 'Use Menu to add dishes, update prices and mark items unavailable.'),
    (target: tourKey('orders'), title: 'Orders and payment verification', text: 'Use Orders to review incoming orders. Verify QR transfers against your payment records before preparing food; confirm cash at pickup.'),
  ];
  bool _loggingOut = false;
  final _store = VendorStore();
  int _index = 0;

  static const _titles = ['Dashboard', 'Menu', 'Orders', 'Outlet'];

  @override
  void initState() {
    super.initState();
    _store.start();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  /// Asks before logging out (Error Prevention / User Control).
  Future<void> _logout() async {
    if (_loggingOut || _store.busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: Text(
          _store.outlet == null
              ? 'Logging out discards any unsaved outlet setup details.'
              : 'You will need to log in again to manage your outlet and orders.',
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

    setState(() => _loggingOut = true);
    try {
      await AuthService().logout();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Logout failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: buildVendorTheme(),
      child: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final hasOutlet = _store.outlet != null;
          final ready = !_store.loading && _store.error == null;
          if (ready && hasOutlet) tutorialReady();
          return Scaffold(
            appBar: AppBar(
              leading: const Padding(
                padding: EdgeInsets.all(8),
                child: UniFoodLogo(),
              ),
              title: Text(
                ready && !hasOutlet ? 'Set up outlet' : _titles[_index],
              ),
              actions: [
                IconButton(
                  tooltip: 'Help: Quick Guide',
                  icon: const Icon(Icons.help_outline),
                  onPressed: ready && hasOutlet ? showTutorial : null,
                ),
                IconButton(
                  tooltip: 'Log out',
                  icon: const Icon(Icons.logout),
                  onPressed: _loggingOut || _store.busy ? null : _logout,
                ),
              ],
            ),
            body: _store.error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Unable to load your vendor data: ${_store.error}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _store.busy ? null : _store.start,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : !ready
                ? const Center(child: CircularProgressIndicator())
                : !hasOutlet
                ? VendorOutletScreen(store: _store, isSetup: true)
                : IndexedStack(
                    index: _index,
                    children: [
                      VendorDashboardScreen(
                        store: _store,
                        onGoTo: (i) => setState(() => _index = i),
                      ),
                      VendorMenuScreen(store: _store),
                      VendorOrdersScreen(store: _store),
                      VendorOutletScreen(store: _store),
                    ],
                  ),
            floatingActionButton: ready && hasOutlet && _index == 1
                ? FloatingActionButton.extended(
                    onPressed: _store.busy
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  VendorMenuItemFormScreen(store: _store),
                            ),
                          ),
                    icon: const Icon(Icons.add),
                    label: const Text('Add item'),
                  )
                : null,
            bottomNavigationBar: !ready || !hasOutlet
                ? null
                : ListenableBuilder(
                    listenable: _store,
                    builder: (context, _) {
                      final newCount = _store.newOrderCount;
                      return NavigationBar(
                        selectedIndex: _index,
                        onDestinationSelected: (i) =>
                            setState(() => _index = i),
                        destinations: [
                          NavigationDestination(
                            icon: Icon(Icons.dashboard_outlined),
                            selectedIcon: Icon(Icons.dashboard),
                            label: 'Dashboard',
            key: tourKey('dashboard'),
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.restaurant_menu_outlined),
                            selectedIcon: Icon(Icons.restaurant_menu),
                            label: 'Menu',
            key: tourKey('menu'),
                          ),
                          NavigationDestination(
                            icon: Badge(
                              isLabelVisible: newCount > 0,
                              label: Text('$newCount'),
                              child: const Icon(Icons.receipt_long_outlined),
                            ),
                            selectedIcon: const Icon(Icons.receipt_long),
                            label: 'Orders',
            key: tourKey('orders'),
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.storefront_outlined),
                            selectedIcon: Icon(Icons.storefront),
                            label: 'Outlet',
            key: tourKey('outlet'),
                          ),
                        ],
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
