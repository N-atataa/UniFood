import 'package:material_ui/material_ui.dart';
import '../../widgets/role_tutorial.dart';

import '../../models/menu_item_model.dart';
import '../../models/outlet_model.dart';
import '../../services/auth_service.dart';
import '../../services/menu_service.dart';
import '../../services/outlet_service.dart';
import '../../theme/unifood_theme.dart';
import '../../utils/display_format.dart';
import '../../widgets/media_thumbnail.dart';
import '../../widgets/unifood_logo.dart';
import 'cart_screen.dart';
import 'customer_cart.dart';
import 'order_tracking_screen.dart';
import 'outlet_menu_screen.dart';
import 'outlet_map_view.dart';

class HomeDiscoveryScreen extends StatefulWidget {
  const HomeDiscoveryScreen({super.key, this.tutorialUid});
  final String? tutorialUid;

  @override
  State<HomeDiscoveryScreen> createState() => _HomeDiscoveryScreenState();
}

class _HomeDiscoveryScreenState extends State<HomeDiscoveryScreen> with RoleTutorial<HomeDiscoveryScreen> {
  @override
  String? get tutorialUid => widget.tutorialUid;
  @override
  String get tutorialRole => 'customer';
  @override
  List<TourStep> get tutorialSteps => [
    (target: tourKey(_tab == 2 ? 'discover' : 'search'), title: 'Discover and search', text: 'Search by food or outlet name on Discover. Open a result to see its outlet menu.'),
    (target: tourKey('outlets'), title: 'List and map', text: 'Choose Outlets, then List or Map to browse visible campus outlets.'),
    (target: tourKey('cart'), title: 'Menu and cart', text: 'Add available items from one open outlet. Open your cart here to review quantities.'),
    (target: tourKey('cart'), title: 'Checkout and payment', text: 'From the cart, review the total and choose cash or an available outlet QR. Submit QR payment details only after paying.'),
    (target: tourKey('orders'), title: 'Track your order', text: 'Open Orders to check vendor verification and follow preparation through collection.'),
  ];
  final _cart = CustomerCart();
  final _outlets = OutletService().watchVisibleOutlets();
  int _tab = 0;
  String _filter = 'All';
  String _query = '';
  bool _loggingOut = false;
  bool _showMap = false;

  @override
  void dispose() {
    _cart.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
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

  void _openOutlet(OutletModel outlet) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OutletMenuScreen(outlet: outlet, cart: _cart),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFood = _tab == 0;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        title: Row(
          children: [
            if (_tab != 2) ...[const UniFoodLogo(), const SizedBox(width: 8)],
            Expanded(child: Text(_tab == 2 ? 'Your Orders' : 'UniFood')),
          ],
        ),
        actions: [
          IconButton(tooltip: 'Help: Quick Guide', icon: const Icon(Icons.help_outline), onPressed: showTutorial),
          CustomerCartButton(key: tourKey('cart'), cart: _cart),
          IconButton(
            tooltip: 'Log out',
            onPressed: _loggingOut ? null : _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _tab == 2
          ? const OrderTrackingScreen(embedded: true)
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isFood ? 'What are you craving?' : 'Campus outlets',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: ValueKey(_tab),
                        onChanged: (value) =>
                            setState(() => _query = value.trim().toLowerCase()),
                        decoration: InputDecoration(
                          hintText: isFood
                              ? 'Search food or outlets'
                              : 'Search outlets',
                          prefixIcon: Icon(Icons.search, key: tourKey('search')),
                        ),
                      ),
                      if (!isFood) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: ['All', 'Open', 'Closed'].map((filter) {
                            final selected = _filter == filter;
                            return ChoiceChip(
                              label: Text(filter),
                              selected: selected,
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : UfColors.navy,
                              ),
                              onSelected: (_) =>
                                  setState(() => _filter = filter),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment<bool>(
                                value: false,
                                label: Text('List'),
                                icon: Icon(Icons.view_list_outlined),
                              ),
                              ButtonSegment<bool>(
                                value: true,
                                label: Text('Map'),
                                icon: Icon(Icons.map_outlined),
                              ),
                            ],
                            selected: {_showMap},
                            onSelectionChanged: (selection) {
                              setState(() => _showMap = selection.first);
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<List<OutletModel>>(
                    stream: _outlets,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text(
                            'Unable to load outlets. Please try again.',
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      tutorialReady();
                      final visible = snapshot.data!
                          .where((outlet) => outlet.isVisible)
                          .toList();
                      final outlets = isFood
                          ? visible
                          : visible.where((outlet) {
                              final matches =
                                  '${outlet.name} ${outlet.address} ${outlet.description}'
                                      .toLowerCase()
                                      .contains(_query);
                              return matches &&
                                  (_filter == 'All' ||
                                      (_filter == 'Open'
                                          ? outlet.isOpen
                                          : !outlet.isOpen));
                            }).toList();
                      if (outlets.isEmpty) {
                        return const Center(
                          child: Text('No matching outlets found.'),
                        );
                      }

                      if (!isFood && _showMap) {
                        return OutletMapView(
                          outlets: outlets,
                          onOpenOutlet: _openOutlet,
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: outlets.length,
                        itemBuilder: (context, index) {
                          final outlet = outlets[index];
                          return isFood
                              ? _FoodGroup(
                                  key: ValueKey('food-${outlet.outletId}'),
                                  outlet: outlet,
                                  query: _query,
                                  onOpen: () => _openOutlet(outlet),
                                )
                              : _OutletCard(
                                  key: ValueKey(outlet.outletId),
                                  outlet: outlet,
                                  onOpen: () => _openOutlet(outlet),
                                );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) {
          if (index == _tab) return;
          setState(() {
            _tab = index;
            _query = '';
          });
        },
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Discover',
            key: tourKey('discover'),
          ),
          // No distance claim or simulated map until GPS is implemented.
          NavigationDestination(
            icon: Icon(Icons.place_outlined),
            selectedIcon: Icon(Icons.place),
            label: 'Outlets',
            key: tourKey('outlets'),
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Orders',
            key: tourKey('orders'),
          ),
        ],
      ),
    );
  }
}

class _OutletCard extends StatelessWidget {
  const _OutletCard({super.key, required this.outlet, required this.onOpen});
  final OutletModel outlet;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MediaThumbnail(
              path: outlet.imagePath,
              width: 78,
              height: 78,
              fallbackIcon: Icons.storefront_outlined,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    outlet.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(outlet.address),
                  Text(formatHours(outlet.openingTime, outlet.closingTime)),
                  const SizedBox(height: 6),
                  UfStatusPill(
                    label: outlet.isOpen ? 'Open' : 'Closed',
                    tone: outlet.isOpen ? UfTone.positive : UfTone.negative,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: UfColors.navy),
          ],
        ),
      ),
    ),
  );
}

/// Subscribes only to menus of currently visible outlets. Food cards lead
/// to the existing outlet menu, where cart restrictions remain enforced.
class _FoodGroup extends StatefulWidget {
  const _FoodGroup({
    super.key,
    required this.outlet,
    required this.query,
    required this.onOpen,
  });
  final OutletModel outlet;
  final String query;
  final VoidCallback onOpen;

  @override
  State<_FoodGroup> createState() => _FoodGroupState();
}

class _FoodGroupState extends State<_FoodGroup> {
  late final _menu = MenuService().watchMenuItemsByOutlet(
    widget.outlet.outletId,
  );

  @override
  Widget build(BuildContext context) => StreamBuilder<List<MenuItemModel>>(
    stream: _menu,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _OutletCard(outlet: widget.outlet, onOpen: widget.onOpen);
      }
      if (!snapshot.hasData) {
        return const Padding(
          padding: EdgeInsets.all(12),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      final outlet = widget.outlet;
      final items = snapshot.data!
          .where(
            (item) =>
                '${item.name} ${item.description} ${item.category} ${outlet.name} ${outlet.address}'
                    .toLowerCase()
                    .contains(widget.query),
          )
          .toList();
      if (items.isEmpty) {
        if (widget.query.isNotEmpty) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Text('No matching food at ${outlet.name}.'),
          );
        }
        return _OutletCard(outlet: outlet, onOpen: widget.onOpen);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
            child: Text(
              outlet.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final item in items)
            Card(
              key: ValueKey(item.menuItemId),
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: widget.onOpen,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      MediaThumbnail(
                        path: item.imagePath,
                        width: 64,
                        height: 64,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(item.category),
                            Text(
                              item.formattedPrice,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            UfStatusPill(
                              label: outlet.isOpen && item.isAvailable
                                  ? 'Available'
                                  : !outlet.isOpen
                                  ? 'Outlet closed'
                                  : 'Unavailable',
                              tone: outlet.isOpen && item.isAvailable
                                  ? UfTone.positive
                                  : UfTone.negative,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: UfColors.navy),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
