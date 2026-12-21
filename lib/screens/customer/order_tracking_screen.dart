import 'package:material_ui/material_ui.dart';

import '../../models/order_model.dart';
import '../../models/outlet_model.dart';
import '../../services/order_service.dart';
import '../../services/outlet_service.dart';
import 'order_detail_screen.dart';

String orderStatusLabel(String status) => switch (status) {
  'received' => 'Order Received',
  'preparing' => 'Preparing',
  'ready_for_pickup' => 'Ready for Pickup',
  'collected' => 'Collected',
  _ => status,
};

String paymentStatusLabel(String status) => switch (status) {
  'pending' => 'Payment Pending',
  'awaiting_verification' => 'Awaiting Verification',
  'verified' => 'Payment Verified',
  'rejected' => 'Payment Rejected',
  _ => status,
};

class OrderOutletName extends StatefulWidget {
  const OrderOutletName({super.key, required this.outletId});
  final String outletId;
  @override
  State<OrderOutletName> createState() => _OrderOutletNameState();
}

class _OrderOutletNameState extends State<OrderOutletName> {
  late final Future<OutletModel?> _outlet = OutletService().getOutletById(
    widget.outletId,
  );
  @override
  Widget build(BuildContext context) => FutureBuilder<OutletModel?>(
    future: _outlet,
    builder: (context, snapshot) => Text(
      snapshot.data?.name ?? 'Outlet: ${widget.outletId}',
      style: const TextStyle(fontWeight: FontWeight.bold),
    ),
  );
}

class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key});
  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final _orders = OrderService().watchMyCustomerOrders();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Order Tracking')),
    body: StreamBuilder<List<OrderModel>>(
      stream: _orders,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Unable to load orders: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final orders = snapshot.data!;
        if (orders.isEmpty) return const Center(child: Text('No orders yet.'));
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            return Card(
              key: ValueKey(order.orderId),
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OrderDetailScreen(orderId: order.orderId),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: OrderOutletName(
                              key: ValueKey(order.outletId),
                              outletId: order.outletId,
                            ),
                          ),
                          Text(
                            order.formattedTotal,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Order #${order.orderId.substring(0, order.orderId.length > 8 ? 8 : order.orderId.length)}',
                      ),
                      if (order.submittedAt != null)
                        Text(
                          MaterialLocalizations.of(context)
                              .formatShortDate(order.submittedAt!.toDate()),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        order.items
                            .map((item) => '${item.quantity} × ${item.name}')
                            .join(', '),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Chip(label: Text(orderStatusLabel(order.status))),
                          Chip(
                            label: Text(
                              paymentStatusLabel(order.payment.status),
                            ),
                          ),
                        ],
                      ),
                      const Align(
                        alignment: Alignment.centerRight,
                        child: Text('View Order Details'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}
