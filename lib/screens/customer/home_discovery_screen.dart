import 'package:flutter/material.dart';
import '../../models/order_model.dart';
import '../../models/outlet_model.dart';
import 'cart_screen.dart';
import 'order_tracking_screen.dart';
import 'outlet_menu_screen.dart';

class HomeDiscoveryScreen extends StatefulWidget {
  const HomeDiscoveryScreen({super.key});

  @override
  State<HomeDiscoveryScreen> createState() => _HomeDiscoveryScreenState();
}

class _HomeDiscoveryScreenState extends State<HomeDiscoveryScreen> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final Map<String, int> _cartQuantities = {};
  final List<CustomerOrderModel> _orders = [];

  static const List<String> _categories = [
    'All',
    'Rice & Meals',
    'Noodles & Soup',
    'Drinks',
    'Snacks',
  ];

  int get _totalCartItems {
    return _cartQuantities.values.fold<int>(0, (sum, qty) => sum + qty);
  }

  void _addItemToCart(MenuItemModel item) {
    setState(() {
      _cartQuantities[item.id] = (_cartQuantities[item.id] ?? 0) + 1;
    });
  }

  void _updateQuantity(String itemId, int delta) {
    setState(() {
      final nextQty = (_cartQuantities[itemId] ?? 0) + delta;
      if (nextQty <= 0) {
        _cartQuantities.remove(itemId);
      } else {
        _cartQuantities[itemId] = nextQty;
      }
    });
  }

  void _clearCart() {
    setState(() {
      _cartQuantities.clear();
    });
  }

  void _addOrder(CustomerOrderModel order) {
    setState(() {
      _orders.insert(0, order);
    });
  }

  void _openOrderTracking() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderTrackingScreen(orders: _orders),
      ),
    );
  }

  List<OutletModel> get _filteredOutlets {
    return sampleOutlets.where((outlet) {
      final matchesCategory =
          _selectedCategory == 'All' || outlet.category == _selectedCategory;
      final q = _searchQuery.toLowerCase();
      final matchesOutlet = outlet.name.toLowerCase().contains(q) ||
          outlet.location.toLowerCase().contains(q);
      final matchesFood = outlet.menuItems.any(
        (item) => item.name.toLowerCase().contains(q),
      );
      return matchesCategory && (matchesOutlet || matchesFood);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final outlets = _filteredOutlets;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'UniFood',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
            Text(
              'UNIMAS Campus Cafeterias',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Order Tracking',
            icon: Badge(
              label: Text('${_orders.length}'),
              isLabelVisible: _orders.isNotEmpty,
              child: const Icon(Icons.receipt_long_outlined),
            ),
            onPressed: _openOrderTracking,
          ),
          IconButton(
            icon: Badge(
              label: Text('$_totalCartItems'),
              isLabelVisible: _totalCartItems > 0,
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            tooltip: 'View Cart',
            onPressed: () async {
              final ordered = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => CartScreen(
                    cartQuantities: _cartQuantities,
                    onUpdateQuantity: _updateQuantity,
                    onClearCart: _clearCart,
                    onOrderPlaced: _addOrder,
                  ),
                ),
              );
              setState(() {});
              if (ordered == true && mounted) {
                _openOrderTracking();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Search cafeteria or food...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = _selectedCategory == category;
                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() => _selectedCategory = category);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: outlets.isEmpty
                ? const Center(child: Text('No matching outlets found.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: outlets.length,
                    itemBuilder: (context, index) {
                      final outlet = outlets[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(14),
                          leading: CircleAvatar(
                            radius: 26,
                            child: Text(
                              outlet.name[0],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                          title: Text(
                            outlet.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${outlet.location} • ${outlet.prepMinutes} mins • ★ ${outlet.rating}',
                            ),
                          ),
                          trailing: Chip(
                            label: Text(
                              outlet.isOpen ? 'Open' : 'Closed',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          onTap: () async {
                            final ordered = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OutletMenuScreen(
                                  outlet: outlet,
                                  cartQuantities: _cartQuantities,
                                  onAddItem: _addItemToCart,
                                  onUpdateQuantity: _updateQuantity,
                                  onClearCart: _clearCart,
                                  onOrderPlaced: _addOrder,
                                ),
                              ),
                            );
                            setState(() {});
                            if (ordered == true && mounted) {
                              _openOrderTracking();
                            }
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}