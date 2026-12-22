import 'dart:async';

import '../../services/auth_service.dart';
import '../../services/order_service.dart';
import '../../models/order_model.dart';
import '../../widgets/top_notification.dart';
import 'customer_order_notices.dart';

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

  StreamSubscription<OrderSnapshot>? _orderSub;
  var _orderSnapshot = const AsyncSnapshot<List<OrderModel>>.waiting();

  @override
  void initState() {
    super.initState();
    final auth = AuthService();
    final uid = auth.currentUserId;
    if (uid == null) return;
    final notices = CustomerOrderNotices(uid);
    _orderSub = OrderService().watchMyCustomerOrderSnapshots().listen(
      (snapshot) {
        if (!mounted || auth.currentUserId != uid) return;
        final message = notices.observe(snapshot);
        setState(
          () => _orderSnapshot = AsyncSnapshot.withData(
            ConnectionState.active,
            snapshot.orders,
          ),
        );
        if (message != null) showTopNotification(context, message, owner: this);
      },
      onError: (Object error) {
        if (!mounted || auth.currentUserId != uid) return;
        notices.reset();
        setState(
          () => _orderSnapshot = AsyncSnapshot.withError(
            ConnectionState.active,
            error,
          ),
        );
      },
    );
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
    unawaited(_orderSub?.cancel());
    dismissOwnedTopNotification(this);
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
      backgroundColor: UfColors.pageBackground,
      appBar: AppBar(
        leadingWidth: 76,
        titleSpacing: 8,
        leading: const Padding(
          padding: EdgeInsets.only(left: 16),
          child: UniFoodLogo(),
        ),
        title: Text(_tab == 2 ? 'Your Orders' : 'UniFood'),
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
          ? OrderTrackingScreen(embedded: true, snapshot: _orderSnapshot)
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

                      String? distanceTo(OutletModel outlet) =>
                          location != null && hasMappableLocation(outlet)
                          ? formatDistance(
                              location,
                              LatLng(outlet.latitude, outlet.longitude),
                            )
                          : null;
                      if (isFood) {
                        return _DiscoverMenus(
                          outlets: outlets,
                          query: _query,
                          onOpen: _openOutlet,
                          distanceTo: distanceTo,
                        );
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: outlets.length,
                        itemBuilder: (context, index) {
                          final outlet = outlets[index];
                          return _OutletCard(
                            key: ValueKey(outlet.outletId),
                            outlet: outlet,
                            distance: distanceTo(outlet),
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

class _DiscoverMenus extends StatefulWidget {
  const _DiscoverMenus({
    required this.outlets,
    required this.query,
    required this.onOpen,
    required this.distanceTo,
  });
  final List<OutletModel> outlets;
  final String query;
  final ValueChanged<OutletModel> onOpen;
  final String? Function(OutletModel) distanceTo;
  @override
  State<_DiscoverMenus> createState() => _DiscoverMenusState();
}

class _DiscoverMenusState extends State<_DiscoverMenus> {
  final _menus = <String, List<MenuItemModel>>{};
  final _subscriptions = <String, StreamSubscription<List<MenuItemModel>>>{};
  final _errors = <String>{};
  String? _category;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_DiscoverMenus oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final ids = widget.outlets.map((o) => o.outletId).toSet();
    for (final id in _subscriptions.keys.toList()) {
      if (ids.contains(id)) continue;
      unawaited(_subscriptions.remove(id)!.cancel());
      _menus.remove(id);
      _errors.remove(id);
    }
    for (final id in ids) {
      _subscriptions.putIfAbsent(
        id,
        () => MenuService()
            .watchMenuItemsByOutlet(id)
            .listen(
              (items) {
                if (mounted) {
                  setState(() {
                    _menus[id] = items;
                    _errors.remove(id);
                  });
                }
              },
              onError: (Object error) {
                if (mounted) {
                  setState(() {
                    _menus.remove(id);
                    _errors.add(id);
                  });
                }
              },
            ),
      );
    }
  }

  @override
  void dispose() {
    for (final sub in _subscriptions.values) {
      unawaited(sub.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = <String, String>{};
    for (final items in _menus.values) {
      for (final item in items) {
        final label = item.category.trim();
        if (label.isNotEmpty) {
          labels.putIfAbsent(label.toLowerCase(), () => label);
        }
      }
    }
    final categories = labels.keys.toList()..sort();
    final selected = labels.containsKey(_category) ? _category : null;
    final groups = <Widget>[];
    for (final outlet in widget.outlets) {
      final menu = _menus[outlet.outletId];
      if (menu == null) continue;
      final preview = discoverMenuItems(
        menu,
        category: selected,
        query: widget.query,
        outletText: '${outlet.name} ${outlet.address}',
      );
      if (preview.isNotEmpty) {
        groups.add(
          _FoodGroup(
            outlet: outlet,
            items: preview,
            distance: widget.distanceTo(outlet),
            onOpen: () => widget.onOpen(outlet),
          ),
        );
      } else if (selected == null &&
          '${outlet.name} ${outlet.address}'.toLowerCase().contains(
            widget.query,
          )) {
        groups.add(
          _OutletCard(
            outlet: outlet,
            distance: widget.distanceTo(outlet),
            onOpen: () => widget.onOpen(outlet),
          ),
        );
      }
    }
    final loading = _menus.length + _errors.length < _subscriptions.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final key in <String?>[null, ...categories])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(key == null ? 'All' : labels[key]!),
                    selected: selected == key,
                    onSelected: (_) => setState(() => _category = key),
                  ),
                ),
            ],
          ),
        ),
        if (loading)
          const LinearProgressIndicator(semanticsLabel: 'Loading menus'),
        if (_errors.isNotEmpty)
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Some menus could not be loaded. You can still browse Outlets.',
            ),
          ),
        Expanded(
          child: groups.isEmpty
              ? Center(
                  child: Text(
                    loading ? 'Loading food?' : 'No matching food or outlets.',
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: groups,
                ),
        ),
      ],
    );
  }
}

class _FoodGroup extends StatelessWidget {
  const _FoodGroup({
    required this.outlet,
    required this.items,
    required this.onOpen,
    this.distance,
  });
  final OutletModel outlet;
  final List<MenuItemModel> items;
  final VoidCallback onOpen;
  final String? distance;
  @override
  Widget build(BuildContext context) {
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
        if (distance != null) Text(distance!),
        TextButton(onPressed: onOpen, child: const Text('View Full Menu')),
        for (final item in items)
          Card(
            key: ValueKey(item.menuItemId),
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    MediaThumbnail(path: item.imagePath, width: 72, height: 72),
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
                            style: const TextStyle(fontWeight: FontWeight.bold),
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
  }
}

List<MenuItemModel> discoverMenuItems(
  List<MenuItemModel> menu, {
  required String? category,
  required String query,
  required String outletText,
}) {
  final matches = menu.where(
    (item) =>
        (category == null || item.category.trim().toLowerCase() == category) &&
        '${item.name} ${item.description} ${item.category} $outletText'
            .toLowerCase()
            .contains(query),
  );
  final items = query.isEmpty ? matches.where((i) => i.isAvailable) : matches;
  return (category == null && query.isEmpty ? items.take(3) : items).toList();
}
