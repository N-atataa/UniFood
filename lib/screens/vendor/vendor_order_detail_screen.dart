import 'package:material_ui/material_ui.dart';

import '../../utils/display_format.dart';

import 'vendor_models.dart';
import 'vendor_store.dart';
import 'vendor_theme.dart';
import 'vendor_widgets.dart';

/// Order items, totals, payment verification and order status updates.
///
/// Sections follow the Task 2 Figma "Manage Orders" detail page:
/// Order Details, Payment Information, Order Status.
class VendorOrderDetailScreen extends StatelessWidget {
  final String orderId;
  final VendorStore store;

  const VendorOrderDetailScreen({
    super.key,
    required this.orderId,
    required this.store,
  });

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
            child: const Text('Cancel'),
          ),
          FilledButton(
            // Destructive actions are red so they are not confused with
            // the normal navy confirm button.
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: UfColors.destructiveAction,
                    foregroundColor: Colors.white,
                  )
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Theme(
      data: buildVendorTheme(),
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (store.error != null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Order')),
              body: const Center(
                child: Text(
                  'Unable to load current order. Return to the dashboard and retry.',
                ),
              ),
            );
          }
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
          final paymentBlocksProgress = isQr && !order.paymentVerified;
          final cashPickup =
              !isQr && next == OrderStatus.collected && order.isPending;
          final blockCollect =
              next == OrderStatus.collected &&
              !order.paymentVerified &&
              !cashPickup;
          final qrReview =
              isQr &&
              order.isAwaitingVerification &&
              order.status == OrderStatus.newOrder;

          return Scaffold(
            appBar: AppBar(title: Text(orderDisplayReference(order.id))),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${order.customerName} • ${timeAgo(order.createdAt)}',
                          style: textTheme.bodyLarge,
                        ),
                      ),
                      StatusChip(status: order.status),
                    ],
                  ),
                  const SizedBox(height: 16),

                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 12),
                    title: Text(
                      'Technical details',
                      style: textTheme.bodySmall,
                    ),
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SelectableText(
                          'Order ID: ${order.id}',
                          style: textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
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
                              Text(
                                rm(order.total),
                                style: textTheme.titleMedium,
                              ),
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
                          if (order.transactionReference?.isNotEmpty ==
                              true) ...[
                            const SizedBox(height: 8),
                            SelectableText(
                              'Transaction reference: ${order.transactionReference}',
                            ),
                          ],
                          if (qrReview) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'Check your payment records before verifying. Customer submission alone is not proof of receipt.',
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.qr_code_scanner),
                              label: const Text('Verify QR payment'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: UfColors.positiveAction,
                                side: const BorderSide(
                                  color: UfColors.positiveAction,
                                ),
                              ),
                              onPressed: store.busy
                                  ? null
                                  : () async {
                                      final ok = await _confirm(
                                        context,
                                        title: 'Verify QR payment?',
                                        message:
                                            'Confirm that ${rm(order.total)} was received by QR.',
                                      );
                                      if (ok && context.mounted) {
                                        await runVendorAction(
                                          context,
                                          () => store.verifyQr(order.id),
                                          success: 'QR payment verified.',
                                        );
                                      }
                                    },
                            ),
                            TextButton.icon(
                              icon: const Icon(Icons.cancel_outlined),
                              label: const Text('Reject QR payment'),
                              style: TextButton.styleFrom(
                                foregroundColor: UfColors.destructiveAction,
                              ),
                              onPressed: store.busy
                                  ? null
                                  : () async {
                                      final ok = await _confirm(
                                        context,
                                        title: 'Reject QR payment?',
                                        message: 'The customer will be asked to review their payment and resubmit.',
                                        destructive: true,
                                      );
                                      if (ok && context.mounted) {
                                        await runVendorAction(
                                          context,
                                          () => store.rejectQr(order.id),
                                          success: 'Payment rejected.',
                                        );
                                      }
                                    },
                            ),
                          ] else if (order.status.isActive &&
                              isQr &&
                              !order.paymentVerified)
                            const Text(
                              'Waiting for the customer to submit payment.',
                            )
                          else if (order.status.isActive &&
                              !isQr &&
                              !order.paymentVerified)
                            const Text(
                              'Record cash when the order is ready and the customer collects it.',
                            ),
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
                                onPressed:
                                    store.busy ||
                                        paymentBlocksProgress ||
                                        blockCollect
                                    ? null
                                    : () async {
                                        final ok = await _confirm(
                                          context,
                                          title: switch (next) {
                                            OrderStatus.preparing =>
                                              'Start preparing this order?',
                                            OrderStatus.ready => 'Mark this order as ready for pickup?',
                                            _ =>
                                              cashPickup
                                                  ? 'Record cash and mark as collected?'
                                                  : 'Mark this order as collected?',
                                          },
                                          message: switch (next) {
                                            OrderStatus.preparing => 'The customer will see that preparation has started.',
                                            OrderStatus.ready => 'Confirm the food is ready for the customer to collect.',
                                            _ =>
                                              cashPickup
                                                  ? 'Confirm you received ${rm(order.total)} in cash and handed over the order.'
                                                  : 'Confirm the customer has picked up this order.',
                                          },
                                        );
                                        if (!ok || !context.mounted) return;
                                        await runVendorAction(
                                          context,
                                          () => cashPickup
                                              ? store.collectCash(order.id)
                                              : store.setOrderStatus(
                                                  order.id,
                                                  next,
                                                ),
                                          success: cashPickup
                                              ? 'Cash received and order collected.'
                                              : 'Order status updated.',
                                        );
                                      },

                                child: Text(
                                  cashPickup
                                      ? 'Confirm cash & collect'
                                      : _nextLabel(order.status),
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                            ),
                            if (paymentBlocksProgress || blockCollect)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'QR payment must be verified before the order can progress.',
                                  style: textTheme.bodySmall,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
