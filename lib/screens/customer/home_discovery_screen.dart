import 'package:material_ui/material_ui.dart';

import 'package:latlong2/latlong.dart';

import '../../utils/device_location.dart';
import '../account_profile.dart';
import '../../widgets/role_tutorial.dart';

import '../../models/menu_item_model.dart';
import '../../models/outlet_model.dart';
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

class _HomeDiscoveryScreenState extends State<HomeDiscoveryScreen>
    with RoleTutorial<HomeDiscoveryScreen> {
  @override
  String? get tutorialUid => widget.tutorialUid;
  @override
  String get tutorialRole => 'customer';
  @override
  List<TourStep> get tutorialSteps => [
    (
      target: tourKey('search'),
      title: 'Discover and search',
      text: 'Discover available food across campus. Search by food or outlet name and select an item to explore its outlet menu.',
      tab: 0,
    ),
    (
      target: tourKey('cart'),
      title: 'Menu and cart',
      text: 'Add available food items from an open outlet. Open your cart to review quantities or add more items from the same outlet.',
      tab: 0,
    ),
    (
      target: tourKey('cart'),
      title: 'Checkout and payment',
      text: 'Review your cart and proceed to checkout. Choose cash on pickup or QR payment when available.',
      tab: 0,
    ),
    (
      target: tourKey('outlets'),
      title: 'Explore campus outlets',
      text: 'Browse campus food outlets using List or Map view. Check their operating status, location and available menu items.',
      tab: 1,
    ),
    (
      target: tourKey('orders'),
      title: 'Track your orders',
      text: 'View active and past orders, check payment status and track your order until it is ready for pickup.',
      tab: 2,
    ),
    (
      target: tourKey('profile'),
      title: 'Your profile',
      text: 'View your account information, revisit this Quick Guide or log out from your account profile.',
      tab: 2,
    ),
  ];

  @override
  void selectTutorialTab(int tab) {
    if (!mounted || _tab == tab) return;

    setState(() => _tab = tab);
  }

  final _cart = CustomerCart();
  final _outlets = OutletService().watchVisibleOutlets();
  int _tab = 0;
  String _filter = 'All';
  String _query = '';
  LatLng? _location;
  bool _showMap = false;

  @override
  void dispose() {
    _cart.dispose();
    super.dispose();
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
          IconButton(
            tooltip: 'Help: Quick Guide',
            icon: const Icon(Icons.help_outline),
            onPressed: showTutorial,
          ),
          CustomerCartButton(key: tourKey('cart'), cart: _cart),
          AccountButton(key: tourKey('profile'), onGuide: showTutorial),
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
                          prefixIcon: Icon(
                            Icons.search,
                            key: tourKey('search'),
                          ),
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
                      final location = _location;
                      if (location != null) {
                        double distance(OutletModel outlet) =>
                            hasMappableLocation(outlet)
                            ? const Distance()(
                                location,
                                LatLng(outlet.latitude, outlet.longitude),
                              )
                            : double.infinity;
                        visible.sort((a, b) {
                          final byDistance = distance(a).compareTo(distance(b));
                          return byDistance == 0
                              ? a.name.compareTo(b.name)
                              : byDistance;
                        });
                      }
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
                          location: location,
                          onLocated: (value) =>
                              setState(() => _location = value),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: outlets.length,
                        itemBuilder: (context, index) {
                          final outlet = outlets[index];
                          final distance =
                              location != null && hasMappableLocation(outlet)
                              ? 'Straight-line: ${formatDistance(location, LatLng(outlet.latitude, outlet.longitude))}'
                              : null;
                          return isFood
                              ? _FoodGroup(
                                  key: ValueKey('food-${outlet.outletId}'),
                                  outlet: outlet,
                                  distance: distance,
                                  query: _query,
                                  onOpen: () => _openOutlet(outlet),
                                )
                              : _OutletCard(
                                  key: ValueKey(outlet.outletId),
                                  outlet: outlet,
                                  distance: distance,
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
  const _OutletCard({
    super.key,
    required this.outlet,
    required this.onOpen,
    this.distance,
  });
  final String? distance;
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
              width: 72,
              height: 72,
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
                  if (distance != null) Text(distance!),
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
    this.distance,
    required this.query,
    required this.onOpen,
  });
  final String? distance;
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
        return _OutletCard(
          outlet: widget.outlet,
          onOpen: widget.onOpen,
          distance: widget.distance,
        );
      }
      if (!snapshot.hasData) {
        return const Padding(
          padding: EdgeInsets.all(12),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      final outlet = widget.outlet;
      final matches = snapshot.data!
          .where(
            (item) =>
                '${item.name} ${item.description} ${item.category} ${outlet.name} ${outlet.address}'
                    .toLowerCase()
                    .contains(widget.query),
          )
          .toList();
      final items = widget.query.isEmpty
          ? matches.where((item) => item.isAvailable).take(3)
          : matches;
      if (items.isEmpty) {
        if (widget.query.isNotEmpty &&
            !'${outlet.name} ${outlet.address}'.toLowerCase().contains(
              widget.query,
            )) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Text('No matching food at ${outlet.name}.'),
          );
        }
        return _OutletCard(
          outlet: outlet,
          onOpen: widget.onOpen,
          distance: widget.distance,
        );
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
          if (widget.distance != null) Text(widget.distance!),
          TextButton(
            onPressed: widget.onOpen,
            child: const Text('View Full Menu'),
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
