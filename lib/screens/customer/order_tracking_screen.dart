import 'package:material_ui/material_ui.dart';

import '../../theme/unifood_theme.dart';
import '../../utils/display_format.dart';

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
  'awaiting_verification' => 'Awaiting payment verification',
  'verified' => 'Payment Verified',
  'rejected' => 'Payment Rejected',
  _ => status,
};

class CustomerStatusBadge extends StatelessWidget {
  const CustomerStatusBadge({
    super.key,
    required this.status,
    required this.payment,
    this.cash = false,
  });
  final String status;
  final bool payment;
  final bool cash;
  @override
  Widget build(BuildContext context) => UfStatusPill(
    label: cash && status == 'pending'
        ? 'Cash on pickup'
        : payment
        ? paymentStatusLabel(status)
        : orderStatusLabel(status),
    tone: switch (status) {
      'verified' || 'ready_for_pickup' || 'collected' => UfTone.positive,
      'rejected' => UfTone.negative,
      _ => UfTone.neutral,
    },
  );
}

class OrderOutletName extends StatefulWidget {
  const OrderOutletName({
    super.key,
    required this.outletId,
    this.showPickup = false,
  });
  final bool showPickup;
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
    builder: (context, snapshot) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          snapshot.connectionState == ConnectionState.waiting
              ? 'Loading outlet…'
              : snapshot.data?.name ?? 'Outlet unavailable',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        if (widget.showPickup)
          Text(
            snapshot.connectionState == ConnectionState.waiting
                ? 'Loading pickup location…'
                : 'Pickup: ${snapshot.data?.address ?? "Location unavailable"}',
          ),
      ],
    ),
  );
}

class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key, this.embedded = false});
  final bool embedded;
  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final _orders = OrderService().watchMyCustomerOrders();
  bool _past = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF4F7FA),
    appBar: widget.embedded ? null : AppBar(title: const Text('Your Orders')),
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
        final orders = snapshot.data!
            .where((order) => (order.status == 'collected') == _past)
            .toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final past in [false, true]) ...[
                    ChoiceChip(
                      label: Text(past ? 'Past Orders' : 'Active'),
                      selected: _past == past,
                      labelStyle: TextStyle(
                        color: _past == past ? Colors.white : UfColors.navy,
                      ),
                      onSelected: (_) => setState(() => _past = past),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            Expanded(
              child: orders.isEmpty
                  ? Center(
                      child: Text(
                        _past ? 'No past orders.' : 'No active orders.',
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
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
                                builder: (_) =>
                                    OrderDetailScreen(orderId: order.orderId),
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
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(orderDisplayReference(order.orderId)),
                                  if (order.submittedAt != null)
                                    Text(
                                      MaterialLocalizations.of(context)
                                          .formatShortDate(
                                            order.submittedAt!.toDate(),
                                          ),
                                    ),
                                  const SizedBox(height: 8),
                                  Text(
                                    order.items
                                        .map(
                                          (item) =>
                                              '${item.quantity} × ${item.name}',
                                        )
                                        .join(', '),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      CustomerStatusBadge(
                                        status: order.status,
                                        payment: false,
                                      ),
                                      CustomerStatusBadge(
                                        status: order.payment.status,
                                        payment: true,
                                        cash: order.payment.isCash,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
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
                    ),
            ),
          ],
        );
      },
    ),
  );
}
