import 'package:flutter/material.dart';

import 'vendor_models.dart';
import 'vendor_store.dart';
import 'vendor_theme.dart';
import 'vendor_tutorial_screen.dart';
import 'vendor_widgets.dart';

/// Order items, totals, payment verification and order status updates.
///
/// Sections follow the Task 2 Figma "Manage Orders" detail page:
/// Order Details, Payment Information, Order Status.
class VendorOrderDetailScreen extends StatelessWidget {
  final String orderId;

  const VendorOrderDetailScreen({super.key, required this.orderId});

  OrderStatus? _next(OrderStatus status) {
    switch (status) {
      case OrderStatus.newOrder:
        return OrderStatus.preparing;
      case OrderStatus.preparing:
        return OrderStatus.ready;
      case OrderStatus.ready:
        return OrderStatus.collected;
      default:
        return null;
    }
  }

  String _nextLabel(OrderStatus status) {
    switch (status) {
      case OrderStatus.newOrder:
        return 'Start preparing';
      case OrderStatus.preparing:
        return 'Mark as ready for pickup';
      case OrderStatus.ready:
        return 'Mark as collected';
      default:
        return '';
    }
  }

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
    String backLabel = 'Back',
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(backLabel),
          ),
          FilledButton(
            // Destructive actions are red so they are not confused with
            // the normal navy confirm button.
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: UfColors.negativeText,
                  )
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final store = VendorStore.instance;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final matches = store.orders.where((o) => o.id == orderId);
        if (matches.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Order')),
            body: const Center(child: Text('Order not found.')),
          );
        }
        final order = matches.first;
        final next = _next(order.status);
        final isQr = order.paymentMethod == PaymentMethod.qr;
        final paymentBlocksCollect =
            next == OrderStatus.collected && !order.paymentVerified;

        return Scaffold(
          appBar: AppBar(
            title: Text('Order #${order.id}'),
            actions: const [VendorHelpButton()],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${order.customerName} • ${timeAgo(order.createdAt)}',
                      style: textTheme.bodyLarge,
                    ),
                    StatusChip(status: order.status),
                  ],
                ),
                const SizedBox(height: 16),

                // Order Details
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Order Details', style: textTheme.titleMedium),
                        const SizedBox(height: 8),
                        ...order.lines.map(
                          (line) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text('${line.qty} x ${line.name}'),
                                ),
                                Text(rm(line.subtotal)),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Total', style: textTheme.titleMedium),
                            Text(rm(order.total), style: textTheme.titleMedium),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Payment Information
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Payment Information',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        PaymentChip(order: order),
                        if (!order.paymentVerified &&
                            order.status != OrderStatus.cancelled) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton.icon(
                              icon: Icon(isQr
                                  ? Icons.qr_code_scanner
                                  : Icons.payments_outlined),
                              label: Text(isQr
                                  ? 'Verify QR payment'
                                  : 'Record cash payment'),
                              onPressed: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                final ok = await _confirm(
                                  context,
                                  title: isQr
                                      ? 'Verify QR payment?'
                                      : 'Record cash payment?',
                                  message: isQr
                                      ? 'Confirm that ${rm(order.total)} was received by QR.'
                                      : 'Confirm that you received ${rm(order.total)} in cash.',
                                  action: 'Confirm',
                                );
                                if (ok) {
                                  store.confirmPayment(order.id);
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(isQr
                                          ? 'QR payment verified.'
                                          : 'Cash payment recorded.'),
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Order Status
                if (next != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Order Status', style: textTheme.titleMedium),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: FilledButton(
                              onPressed: paymentBlocksCollect
                                  ? null
                                  : () async {
                                      final messenger =
                                          ScaffoldMessenger.of(context);
                                      // Only the final, hard-to-undo step
                                      // asks for confirmation, to keep
                                      // everyday updates fast.
                                      if (next == OrderStatus.collected) {
                                        final ok = await _confirm(
                                          context,
                                          title: 'Mark as collected?',
                                          message:
                                              'The student has picked up this order. '
                                              'It will move to Completed.',
                                          action: 'Mark collected',
                                        );
                                        if (!ok) return;
                                      }
                                      store.setOrderStatus(order.id, next);
                                      messenger.showSnackBar(
                                        const SnackBar(
                                          content: Text('Order status updated.'),
                                        ),
                                      );
                                    },
                              child: Text(
                                _nextLabel(order.status),
                                style: const TextStyle(fontSize: 16),
                              ),
                            ),
                          ),
                          if (paymentBlocksCollect)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'Verify or record the payment before marking as collected.',
                                style: textTheme.bodySmall,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (order.status == OrderStatus.newOrder)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: UfColors.negativeText,
                      ),
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Cancel order'),
                      onPressed: () async {
                        final ok = await _confirm(
                          context,
                          title: 'Cancel this order?',
                          message: 'The student will see the order as cancelled.',
                          action: 'Cancel order',
                          backLabel: 'Keep order',
                          destructive: true,
                        );
                        if (ok) {
                          store.setOrderStatus(order.id, OrderStatus.cancelled);
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}