import 'package:material_ui/material_ui.dart';

import '../account_profile.dart';
import '../../widgets/role_tutorial.dart';
import '../../widgets/top_notification.dart';

import 'vendor_dashboard_screen.dart';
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

class _VendorHomeScreenState extends State<VendorHomeScreen>
    with RoleTutorial<VendorHomeScreen> {
  @override
  String? get tutorialUid => widget.tutorialUid;
  @override
  String get tutorialRole => 'vendor';
  @override
  List<TourStep> get tutorialSteps => [
    (
      target: tourKey('dashboard'),
      title: 'Your dashboard',
      text: 'View your outlet overview, monitor incoming orders and update your outlet’s open or closed status.',
      tab: 0,
    ),
    (
      target: tourKey('menu'),
      title: 'Manage your menu',
      text: 'Add food items with photos, descriptions and prices. Edit existing items or update their availability.',
      tab: 1,
    ),
    (
      target: tourKey('orders'),
      title: 'Manage customer orders',
      text: 'Review incoming orders and update their preparation and pickup status. Verify QR payments before preparing orders and confirm cash payments upon collection.',
      tab: 2,
    ),
    (
      target: tourKey('outlet'),
      title: 'Manage your outlet',
      text: 'View your outlet information or select Edit Outlet Profile to update its photo, address, map location, operating hours and payment QR code.',
      tab: 3,
    ),
    (
      target: tourKey('profile'),
      title: 'Your account',
      text: 'View your personal account information, revisit this Quick Guide or log out.',
      tab: 3,
    ),
  ];

  @override
  void selectTutorialTab(int tab) {
    if (!mounted || _index == tab) return;

    setState(() => _index = tab);
  }

  late final _store = VendorStore(
    onOrderNotice: (message) {
      if (mounted) showTopNotification(context, message, owner: this);
    },
  );
  int _index = 0;

  static const _titles = ['Dashboard', 'Menu', 'Orders', 'Outlet'];

  @override
  void initState() {
    super.initState();
    _store.start();
  }

  @override
  void dispose() {
    dismissOwnedTopNotification(this);
    _store.dispose();
    super.dispose();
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
              leadingWidth: 76,
              titleSpacing: 8,
              leading: const Padding(
                padding: EdgeInsets.only(left: 16),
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
                AccountButton(
                  key: tourKey('profile'),
                  onGuide: ready && hasOutlet ? showTutorial : null,
                  enabled: !_store.busy,
                  setup: ready && !hasOutlet,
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
