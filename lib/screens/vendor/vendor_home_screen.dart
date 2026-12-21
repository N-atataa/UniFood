import 'package:material_ui/material_ui.dart';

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
  const VendorHomeScreen({super.key});

  @override
  State<VendorHomeScreen> createState() => _VendorHomeScreenState();
}

class _VendorHomeScreenState extends State<VendorHomeScreen> {
  bool _tutorialSeen = false;
  bool _loggingOut = false;
  final _store = VendorStore();
  int _index = 0;

  static const _titles = ['Dashboard', 'Menu', 'Orders', 'Outlet'];

  @override
  void initState() {
    super.initState();
    _store.start();
    if (!_tutorialSeen) {
      _tutorialSeen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showTutorial();
      });
    }
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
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
                text: 'Dashboard: open or close your outlet and see incoming orders.',
              ),
              _GuideRow(
                icon: Icons.restaurant_menu,
                text: 'Menu: add dishes, edit them, and mark them sold out.',
              ),
              _GuideRow(
                icon: Icons.receipt_long_outlined,
                text: 'Orders: verify QR before preparing, or record cash at pickup.',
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
    if (_loggingOut || _store.busy) return;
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
                  tooltip: 'Help',
                  icon: const Icon(Icons.help_outline),
                  onPressed: _showTutorial,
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
