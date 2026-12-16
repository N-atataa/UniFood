import 'package:flutter/material.dart';
import '../../models/order_model.dart';
import '../../models/outlet_model.dart';
import 'checkout_payment_screen.dart';

class CartScreen extends StatefulWidget {
  final Map<String, int> cartQuantities;
  final void Function(String itemId, int delta) onUpdateQuantity;
  final VoidCallback onClearCart;
  final void Function(CustomerOrderModel newOrder) onOrderPlaced;

  const CartScreen({
    super.key,
    required this.cartQuantities,
    required this.onUpdateQuantity,
    required this.onClearCart,
    required this.onOrderPlaced,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final Map<String, MenuItemModel> _itemsById = {
    for (final outlet in sampleOutlets)
      for (final item in outlet.menuItems) item.id: item,
  };

  List<MapEntry<MenuItemModel, int>> get _cartEntries {
    final entries = <MapEntry<MenuItemModel, int>>[];
    widget.cartQuantities.forEach((itemId, qty) {
      final item = _itemsById[itemId];
      if (item != null && qty > 0) {
        entries.add(MapEntry(item, qty));
      }
    });
    return entries;
  }

  double get _subtotal {
    return _cartEntries.fold(
      0.0,
      (sum, entry) => sum + (entry.key.price * entry.value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = _cartEntries;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Your Cart',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (entries.isNotEmpty)
            TextButton(
              onPressed: () {
                widget.onClearCart();
                setState(() {});
              },
              child: const Text('Clear'),
            ),
        ],
      ),
      body: entries.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shopping_bag_outlined, size: 56),
                  const SizedBox(height: 12),
                  const Text(
                    'Your cart is empty',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  const Text('Add items from a campus outlet to get started.'),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.storefront_outlined),
                    label: const Text('Browse Outlets'),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '1. Cart',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '2. Checkout & Payment',
                        style: TextStyle(fontSize: 12),
                      ),
                      Text('3. Confirmation', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      ...entries.map((entry) {
                        final item = entry.key;
                        final qty = entry.value;
                        final lineTotal = item.price * qty;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                        'RM ${item.price.toStringAsFixed(2)} each',
                                        style: TextStyle(
                                          color: Colors.grey.shade700,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'RM ${lineTotal.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.remove_circle_outline,
                                      ),
                                      onPressed: () {
                                        widget.onUpdateQuantity(item.id, -1);
                                        setState(() {});
                                      },
                                    ),
                                    Text(
                                      '$qty',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.add_circle_outline,
                                      ),
                                      onPressed: () {
                                        widget.onUpdateQuantity(item.id, 1);
                                        setState(() {});
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 4),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.add),
                        label: const Text('Add More Items'),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Subtotal',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'RM ${_subtotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () async {
                              final completed = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CheckoutPaymentScreen(
                                    cartEntries: entries,
                                    subtotal: _subtotal,
                                    onOrderConfirmed: (order) {
                                      widget.onOrderPlaced(order);
                                      widget.onClearCart();
                                    },
                                  ),
                                ),
                              );
                              if (!context.mounted) return;
                              if (completed == true) {
                                Navigator.of(context).pop(true);
                              } else {
                                setState(() {});
                              }
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'Proceed to Checkout',
                                style: TextStyle(fontSize: 16),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}