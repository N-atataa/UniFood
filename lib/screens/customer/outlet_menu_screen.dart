import 'package:material_ui/material_ui.dart';

import '../../theme/unifood_theme.dart';
import '../../utils/display_format.dart';
import '../../widgets/media_thumbnail.dart';

import '../../models/menu_item_model.dart';
import '../../models/outlet_model.dart';
import '../../services/menu_service.dart';
import '../../services/outlet_service.dart';
import 'cart_screen.dart';
import 'customer_cart.dart';

class OutletMenuScreen extends StatefulWidget {
  const OutletMenuScreen({
    super.key,
    required this.outlet,
    required this.cart,
    this.returnToCart = false,
  });

  final OutletModel outlet;
  final CustomerCart cart;
  final bool returnToCart;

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

  void _openCart() {
    if (widget.returnToCart) {
      Navigator.pop(context);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CartScreen(cart: widget.cart)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.outlet.name),
        actions: [CustomerCartButton(cart: widget.cart, onPressed: _openCart)],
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
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(24),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MediaThumbnail(
                      path: outlet.imagePath,
                      width: 84,
                      height: 84,
                      fallbackIcon: Icons.storefront_outlined,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            outlet.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(outlet.address),
                          Text(
                            formatHours(outlet.openingTime, outlet.closingTime),
                          ),
                          const SizedBox(height: 6),
                          UfStatusPill(
                            label: outlet.isOpen ? 'Open' : 'Closed',
                            tone: outlet.isOpen
                                ? UfTone.positive
                                : UfTone.negative,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
                                  MediaThumbnail(
                                    path: item.imagePath,
                                    width: 64,
                                    height: 64,
                                  ),
                                  const SizedBox(width: 10),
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
                                        if (item.description.isNotEmpty)
                                          Text(item.description),
                                        Text(item.category),
                                        const SizedBox(height: 8),
                                        Text(
                                          item.formattedPrice,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        UfStatusPill(
                                          label:
                                              outlet.isOpen && item.isAvailable
                                              ? 'Available'
                                              : 'Unavailable',
                                          tone:
                                              outlet.isOpen && item.isAvailable
                                              ? UfTone.positive
                                              : UfTone.negative,
                                        ),
                                        if (quantity > 0)
                                          Text('$quantity in cart'),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton.filled(
                                    tooltip: 'Add ${item.name} to cart',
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
                                    icon: const Icon(Icons.add),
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
              AnimatedBuilder(
                animation: widget.cart,
                builder: (context, _) => widget.cart.count == 0
                    ? const SizedBox.shrink()
                    : SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _openCart,
                              icon: const Icon(Icons.shopping_bag_outlined),
                              label: Text(
                                'View cart · ${widget.cart.count} items',
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
