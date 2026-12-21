import 'package:material_ui/material_ui.dart';

import '../../models/menu_item_model.dart';
import '../../models/outlet_model.dart';
import '../../services/menu_service.dart';
import '../../services/outlet_service.dart';

class OutletMenuScreen extends StatefulWidget {
  const OutletMenuScreen({super.key, required this.outletId});

  final String outletId;

  @override
  State<OutletMenuScreen> createState() => _OutletMenuScreenState();
}

class _OutletMenuScreenState extends State<OutletMenuScreen> {
  final OutletService _outletService = OutletService();
  final MenuService _menuService = MenuService();

  late final Stream<OutletModel?> _outletStream;
  late final Stream<List<MenuItemModel>> _menuStream;

  @override
  void initState() {
    super.initState();

    _outletStream = _outletService.watchOutletById(widget.outletId);

    _menuStream = _menuService.watchMenuItemsByOutlet(widget.outletId);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OutletModel?>(
      stream: _outletStream,
      builder: (context, outletSnapshot) {
        if (outletSnapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Outlet Menu')),
            body: const Center(child: Text('Unable to access this outlet.')),
          );
        }

        if (outletSnapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: const Text('Outlet Menu')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final outlet = outletSnapshot.data;

        if (outlet == null || !outlet.isVisible) {
          return Scaffold(
            appBar: AppBar(title: const Text('Outlet Menu')),
            body: const Center(
              child: Text('This outlet is no longer available.'),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  outlet.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                Text(
                  outlet.isOpen ? 'Open' : 'Closed',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
            actions: const [
              IconButton(
                tooltip: 'Cart — integration pending',
                icon: Icon(Icons.shopping_bag_outlined),
                onPressed: null,
              ),
            ],
          ),
          body: StreamBuilder<List<MenuItemModel>>(
            stream: _menuStream,
            builder: (context, menuSnapshot) {
              if (menuSnapshot.hasError) {
                return Center(
                  child: Text(
                    'Unable to load menu: ${menuSnapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                );
              }

              if (!menuSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final menuItems = menuSnapshot.data!;

              if (menuItems.isEmpty) {
                return const Center(
                  child: Text('No menu items available yet.'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: menuItems.length,
                itemBuilder: (context, index) {
                  final item = menuItems[index];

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
                                  item.formattedPrice,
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
                              const FilledButton.tonal(
                                onPressed: null,
                                child: Text('Add'),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.isAvailable ? 'Available' : 'Unavailable',
                                style: TextStyle(
                                  color: item.isAvailable
                                      ? Colors.green.shade700
                                      : Colors.red.shade700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
