import 'package:flutter/material.dart';
import '../../models/order_model.dart';
import '../../models/outlet_model.dart';
import 'cart_screen.dart';

class OutletMenuScreen extends StatefulWidget {
  final OutletModel outlet;
  final Map<String, int> cartQuantities;
  final void Function(MenuItemModel item) onAddItem;
  final void Function(String itemId, int delta) onUpdateQuantity;
  final VoidCallback onClearCart;
  final void Function(CustomerOrderModel newOrder) onOrderPlaced;

  const OutletMenuScreen({
    super.key,
    required this.outlet,
    required this.cartQuantities,
    required this.onAddItem,
    required this.onUpdateQuantity,
    required this.onClearCart,
    required this.onOrderPlaced,
  });

  @override
  State<OutletMenuScreen> createState() => _OutletMenuScreenState();
}

class _OutletMenuScreenState extends State<OutletMenuScreen> {
  int get _totalItemsInCart {
    return widget.cartQuantities.values.fold<int>(0, (sum, qty) => sum + qty);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.outlet.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              '${widget.outlet.location} • ${widget.outlet.prepMinutes} mins',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'View Cart',
            icon: Badge(
              label: Text('$_totalItemsInCart'),
              isLabelVisible: _totalItemsInCart > 0,
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            onPressed: () async {
              final ordered = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => CartScreen(
                    cartQuantities: widget.cartQuantities,
                    onUpdateQuantity: widget.onUpdateQuantity,
                    onClearCart: widget.onClearCart,
                    onOrderPlaced: widget.onOrderPlaced,
                  ),
                ),
              );
              if (!context.mounted) return;
              if (ordered == true) {
                Navigator.of(context).pop(true);
              } else {
                setState(() {});
              }
            },
          ),
        ],
      ),
      body: widget.outlet.menuItems.isEmpty
          ? const Center(child: Text('No menu items available yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: widget.outlet.menuItems.length,
              itemBuilder: (context, index) {
                final item = widget.outlet.menuItems[index];
                final qty = widget.cartQuantities[item.id] ?? 0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.description,
                                style: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'RM ${item.price.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          children: [
                            FilledButton.tonal(
                              onPressed: item.isAvailable
                                  ? () {
                                      widget.onAddItem(item);
                                      setState(() {});
                                      ScaffoldMessenger.of(context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Added ${item.name} to cart',
                                            ),
                                            duration: const Duration(
                                              seconds: 1,
                                            ),
                                          ),
                                        );
                                    }
                                  : null,
                              child: const Text('Add'),
                            ),
                            if (qty > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                'In cart: $qty',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}