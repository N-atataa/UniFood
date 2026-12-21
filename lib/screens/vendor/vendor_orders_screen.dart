import 'package:material_ui/material_ui.dart';

import 'vendor_models.dart';
import 'vendor_store.dart';
import 'vendor_theme.dart';
import 'vendor_widgets.dart';

/// Incoming (active) and past (completed) orders.
///
/// Follows the Task 2 Figma "Manage Orders" page: Active / Completed tabs,
/// plus a heading and a hint so first-time vendors know what to do
/// (Task 3, problems P4 and P5).
class VendorOrdersScreen extends StatefulWidget {
  const VendorOrdersScreen({super.key, required this.store});
  final VendorStore store;

  @override
  State<VendorOrdersScreen> createState() => _VendorOrdersScreenState();
}

class _VendorOrdersScreenState extends State<VendorOrdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Widget _list(List<VendorOrder> orders, String emptyText) {
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(emptyText, textAlign: TextAlign.center),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (context, index) =>
          OrderCard(order: orders[index], store: widget.store),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final active = store.orders.where((o) => o.status.isActive).toList();
        final done = store.orders.where((o) => !o.status.isActive).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Manage Orders', style: textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    Text(
                      'Tap an order to verify payment and update its status.',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            TabBar(
              controller: _tabs,
              labelColor: UfColors.navy,
              unselectedLabelColor: const Color(0xFF444444),
              indicatorColor: UfColors.navy,
              labelStyle: textTheme.titleMedium,
              tabs: [
                Tab(text: 'Active (${active.length})'),
                Tab(text: 'Completed (${done.length})'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _list(active, 'No active orders right now.'),
                  _list(done, 'No completed orders yet.'),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
