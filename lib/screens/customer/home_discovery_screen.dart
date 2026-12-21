import 'package:material_ui/material_ui.dart';

import '../../models/outlet_model.dart';
import '../../services/auth_service.dart';
import '../../services/outlet_service.dart';
import 'cart_screen.dart';
import 'customer_cart.dart';
import 'order_tracking_screen.dart';
import 'outlet_menu_screen.dart';

class HomeDiscoveryScreen extends StatefulWidget {
  const HomeDiscoveryScreen({super.key});

  @override
  State<HomeDiscoveryScreen> createState() => _HomeDiscoveryScreenState();
}

class _HomeDiscoveryScreenState extends State<HomeDiscoveryScreen> {
  final _cart = CustomerCart();
  final _outlets = OutletService().watchVisibleOutlets();
  String _filter = 'All';
  String _query = '';
  bool _loggingOut = false;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'UniFood',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
            Text('UNIMAS Campus Cafeterias', style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Order Tracking',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrderTrackingScreen()),
            ),
          ),
          CustomerCartButton(cart: _cart),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: _loggingOut ? null : _logout,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search cafeteria...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            children: ['All', 'Open', 'Closed']
                .map(
                  (filter) => ChoiceChip(
                    label: Text(filter),
                    selected: _filter == filter,
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
                )
                .toList(),
          ),
          Expanded(
            child: StreamBuilder<List<OutletModel>>(
              stream: _outlets,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Unable to load outlets: ${snapshot.error}'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final outlets = snapshot.data!.where((outlet) {
                  final matches =
                      '${outlet.name} ${outlet.address} ${outlet.description}'
                          .toLowerCase()
                          .contains(_query);
                  return outlet.isVisible &&
                      matches &&
                      (_filter == 'All' ||
                          (_filter == 'Open' ? outlet.isOpen : !outlet.isOpen));
                }).toList();
                if (outlets.isEmpty) {
                  return const Center(
                    child: Text('No matching outlets found.'),
                  );
                }
                return ListView.builder(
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
                            outlet.name.isEmpty
                                ? '?'
                                : outlet.name.substring(0, 1).toUpperCase(),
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
                        subtitle: Text(
                          '${outlet.address}\n${outlet.openingTime} – ${outlet.closingTime}',
                        ),
                        trailing: Chip(
                          label: Text(outlet.isOpen ? 'Open' : 'Closed'),
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                OutletMenuScreen(outlet: outlet, cart: _cart),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
