import 'package:material_ui/material_ui.dart';

import '../../widgets/media_thumbnail.dart';

import '../../models/menu_item_model.dart';
import '../../models/outlet_model.dart';
import '../../services/menu_service.dart';
import '../../services/outlet_service.dart';
import 'checkout_payment_screen.dart';
import 'checkout_progress.dart';
import 'customer_cart.dart';
import 'order_detail_screen.dart';
import 'outlet_menu_screen.dart';

class CustomerCartButton extends StatelessWidget {
  const CustomerCartButton({super.key, required this.cart, this.onPressed});

  final CustomerCart cart;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: cart,
      builder: (context, _) => IconButton(
        tooltip: 'View Cart',
        icon: Badge(
          label: Text('${cart.count}'),
          isLabelVisible: cart.count > 0,
          child: const Icon(Icons.shopping_bag_outlined),
        ),
        onPressed:
            onPressed ??
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CartScreen(cart: cart)),
            ),
      ),
    );
  }
}

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, required this.cart});
  final CustomerCart cart;
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late final _outletId = widget.cart.outletId;
  late final Stream<OutletModel?>? _outlet = _outletId == null
      ? null
      : OutletService().watchOutletById(_outletId);
  late final Stream<List<MenuItemModel>>? _menu = _outletId == null
      ? null
      : MenuService().watchMenuItemsByOutlet(_outletId);
  bool _openingCheckout = false;

  Future<void> _checkout(
    OutletModel? outlet,
    int totalSen, {
    List<String> summaryLines = const [],
  }) async {
    if (_openingCheckout) return;
    setState(() => _openingCheckout = true);
    try {
      final orderId = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => CheckoutPaymentScreen(
            cart: widget.cart,
            outlet: outlet,
            totalSen: totalSen,
            summaryLines: summaryLines,
          ),
        ),
      );
      if (orderId != null && mounted) {
        await Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => OrderDetailScreen(orderId: orderId, fromCheckout: true),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _openingCheckout = false);
    }
  }

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear cart?'),
        content: const Text('Remove all items from your cart?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep items'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) widget.cart.clear();
  }

  @override
  Widget build(BuildContext context) {
    final cart = widget.cart;
    return Scaffold(
      appBar: AppBar(title: const Text('My Cart')),
      body: Column(children: [
        const CheckoutProgress(CheckoutStage.cart),
        Expanded(child: AnimatedBuilder(
        animation: cart,
        builder: (context, _) {
          if (cart.count == 0) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shopping_bag_outlined, size: 56),
                  const SizedBox(height: 12),
                  const Text('Your cart is empty.'),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Continue browsing'),
                  ),
                ],
              ),
            );
          }
          if (cart.attempt != null) {
            final attempt = cart.attempt!;
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    cart.outletName ?? 'Your order',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Checkout is not yet confirmed. Resume the same checkout to avoid creating a duplicate order.',
                  ),
                  const SizedBox(height: 12),
                  Text('Total: ${formatSen(attempt.totalSen)}'),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _openingCheckout
                        ? null
                        : () => _checkout(null, attempt.totalSen),
                    child: const Text('Resume checkout'),
                  ),
                ],
              ),
            );
          }
          return StreamBuilder<OutletModel?>(
            stream: _outlet,
            builder: (context, outletSnap) => StreamBuilder<List<MenuItemModel>>(
              stream: _menu,
              builder: (context, menuSnap) {
                final outlet = outletSnap.data;
                final byId = {
                  for (final item in menuSnap.data ?? <MenuItemModel>[])
                    item.menuItemId: item,
                };
                final ready =
                    !outletSnap.hasError &&
                    !menuSnap.hasError &&
                    menuSnap.hasData &&
                    outlet != null &&
                    outlet.isOpenAndVisible;
                final quantities = cart.quantities;
                final allAvailable = quantities.keys.every(
                  (id) => byId[id]?.isAvailable == true,
                );
                final total = quantities.entries.fold<int>(
                  0,
                  (sum, entry) =>
                      sum + (byId[entry.key]?.priceSen ?? 0) * entry.value,
                );
                return Column(
                  children: [
                    ListTile(
                      title: Text(
                        cart.outletName ?? 'Your outlet',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      trailing: TextButton(
                        onPressed: _clear,
                        child: const Text('Clear'),
                      ),
                    ),
                    if (outletSnap.hasError || menuSnap.hasError)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          'Unable to load current outlet or menu. Checkout is disabled.',
                        ),
                      )
                    else if (!menuSnap.hasData ||
                        outletSnap.connectionState == ConnectionState.waiting)
                      const LinearProgressIndicator()
                    else if (outlet == null || !outlet.isOpenAndVisible)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('This outlet is currently unavailable.'),
                      ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        children: quantities.entries.map((entry) {
                          final item = byId[entry.key];
                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  MediaThumbnail(
                                    path: item?.imagePath ?? '',
                                    width: 48,
                                    height: 48,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item?.name ?? 'Item unavailable',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          item == null
                                              ? 'Price unavailable'
                                              : formatSen(
                                                  item.priceSen * entry.value,
                                                ),
                                        ),
                                        if (item != null && !item.isAvailable)
                                          const Text('Unavailable'),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Decrease quantity',
                                    onPressed: () => cart.decrease(entry.key),
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                  ),
                                  Text('${entry.value}'),
                                  IconButton(
                                    tooltip: 'Increase quantity',
                                    onPressed:
                                        outlet != null &&
                                            ready &&
                                            item != null &&
                                            item.isAvailable
                                        ? () {
                                            final error = cart.add(
                                              outlet,
                                              item,
                                            );
                                            if (error != null) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(content: Text(error)),
                                              );
                                            }
                                          }
                                        : null,
                                    icon: const Icon(Icons.add_circle_outline),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Container(
                        color: Colors.white,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            OutlinedButton.icon(
                              onPressed:
                                  outlet != null &&
                                      ready &&
                                      !cart.isLocked &&
                                      !_openingCheckout
                                  ? () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => OutletMenuScreen(
                                            outlet: outlet,
                                            cart: cart,
                                            returnToCart: true,
                                          ),
                                        ),
                                      );
                                    }
                                  : null,
                              icon: const Icon(Icons.add),
                              label: Text(
                                'Add more from ${outlet?.name ?? cart.outletName ?? 'this outlet'}',
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (!allAvailable && menuSnap.hasData)
                              const Text(
                                'Remove unavailable items before checkout.',
                              ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  allAvailable
                                      ? formatSen(total)
                                      : 'Unavailable',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed:
                                  ready &&
                                      allAvailable &&
                                      total > 0 &&
                                      !_openingCheckout
                                  ? () => _checkout(
                                      outlet,
                                      total,
                                      summaryLines: quantities.entries.map((
                                        entry,
                                      ) {
                                        final item = byId[entry.key]!;
                                        return '${entry.value} × ${item.name} — ${formatSen(item.priceSen * entry.value)}';
                                      }).toList(),
                                    )
                                  : null,
                              child: const Text('Proceed to Checkout'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      )),
      ]),
    );
  }
}
