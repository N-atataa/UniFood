import 'package:material_ui/material_ui.dart';

import '../../models/menu_item_model.dart';
import '../../models/outlet_model.dart';
import '../../services/menu_service.dart';
import '../../services/outlet_service.dart';
import 'cart_screen.dart';
import 'customer_cart.dart';

class OutletMenuScreen extends StatefulWidget {
  const OutletMenuScreen({super.key, required this.outlet, required this.cart});
  final OutletModel outlet;
  final CustomerCart cart;
  @override
  State<OutletMenuScreen> createState() => _OutletMenuScreenState();
}

class _OutletMenuScreenState extends State<OutletMenuScreen> {
  late final _outletStream = OutletService().watchOutletById(
    widget.outlet.outletId,
  );
  late final _menuStream = MenuService().watchMenuItemsByOutlet(
    widget.outlet.outletId,
  );
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.outlet.name),
        actions: [CustomerCartButton(cart: widget.cart)],
      ),
      body: StreamBuilder<OutletModel?>(
        stream: _outletStream,
        builder: (context, outletSnap) {
          if (outletSnap.hasError) {
            return const Center(child: Text('Outlet is unavailable.'));
          }
          if (outletSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final outlet = outletSnap.data;
          if (outlet == null || !outlet.isVisible) {
            return const Center(child: Text('Outlet is unavailable.'));
          }
          return Column(
            children: [
              ListTile(
                title: Text(outlet.address),
                subtitle: Text('${outlet.openingTime} – ${outlet.closingTime}'),
                trailing: Chip(label: Text(outlet.isOpen ? 'Open' : 'Closed')),
              ),
              Expanded(
                child: StreamBuilder<List<MenuItemModel>>(
                  stream: _menuStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text('Unable to load menu: ${snapshot.error}'),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final items = snapshot.data!;
                    if (items.isEmpty) {
                      return const Center(
                        child: Text('No menu items available yet.'),
                      );
                    }
                    return AnimatedBuilder(
                      animation: widget.cart,
                      builder: (context, _) => ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final quantity =
                              widget.cart.quantities[item.menuItemId] ?? 0;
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(item.description),
                                        const SizedBox(height: 8),
                                        Text(
                                          item.formattedPrice,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (!item.isAvailable)
                                          const Text('Unavailable'),
                                        if (quantity > 0)
                                          Text('$quantity in cart'),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton.tonal(
                                    onPressed:
                                        outlet.isOpen &&
                                            item.isAvailable &&
                                            !widget.cart.isLocked
                                        ? () {
                                            final error = widget.cart.add(
                                              outlet,
                                              item,
                                            );
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  error ??
                                                      '${item.name} added to cart.',
                                                ),
                                              ),
                                            );
                                          }
                                        : null,
                                    child: const Text('Add'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
