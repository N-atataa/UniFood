import 'dart:typed_data';

import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';

import '../../utils/display_format.dart';

import '../../models/order_model.dart';
import '../../services/media_service.dart';
import '../../services/order_service.dart';
import '../../services/outlet_service.dart';
import '../../services/payment_service.dart';
import '../../widgets/top_notification.dart';
import 'order_tracking_screen.dart';
import 'checkout_progress.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({
    super.key,
    required this.orderId,
    this.fromCheckout = false,
  });
  final bool fromCheckout;
  final String orderId;
  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  bool _cancelling = false;

  Future<void> _cancel(OrderModel order) async {
    if (_cancelling) return;
    setState(() => _cancelling = true);
    try {
      final qr = order.payment.isQr;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Cancel this order?'),
          content: Text(
            qr
                ? 'Only cancel if you have not transferred money. Cancellation cannot refund a transfer.'
                : 'Your order will not be prepared. This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Keep order'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialog).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(
                qr
                    ? 'I have not transferred money. Cancel order'
                    : 'Cancel order',
              ),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      await OrderService().cancelOrder(order.orderId, confirmedNoTransfer: qr);
      if (mounted) showTopNotification(context, 'Order cancelled.');
    } catch (error) {
      if (mounted) {
        showTopNotification(
          context,
          'Unable to cancel order: $error',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  late final _orderStream = OrderService().watchOrderById(widget.orderId);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.fromCheckout ? 'Checkout & Confirmation' : 'Order Details',
      ),
    ),
    body: StreamBuilder<OrderModel?>(
      stream: _orderStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Unable to load order: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final order = snapshot.data;
        if (order == null) return const Center(child: Text('Order not found.'));
        const statuses = [
          'received',
          'preparing',
          'ready_for_pickup',
          'collected',
        ];
        final stage = statuses.indexOf(order.status);

        final confirmationHeading = order.payment.isCash
            ? 'Order Placed'
            : order.payment.isVerified
            ? 'Order Confirmed'
            : order.payment.isAwaitingVerification
            ? 'Payment Submitted'
            : order.payment.isRejected
            ? 'Review Your Payment'
            : 'Complete Your QR Payment';

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.fromCheckout && !order.isCancelled) ...[
              CheckoutProgress(
                order.payment.isCash || order.payment.isVerified
                    ? CheckoutStage.confirmation
                    : CheckoutStage.payment,
              ),
              Text(
                confirmationHeading,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OrderOutletName(
                      key: ValueKey(order.outletId),
                      outletId: order.outletId,
                      showPickup: true,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Order Reference',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      orderDisplayReference(order.orderId),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 12),
                      title: Text(
                        'Technical details',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: SelectableText(
                            'Order ID: ${order.orderId}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    if (widget.fromCheckout && !order.isCancelled) ...[
                      Text('Total: ${order.formattedTotal}'),

                      if (order.payment.isQr &&
                          (order.payment.isPending || order.payment.isRejected))
                        const Text(
                          'Your order has been created. Follow the payment instructions below. Do not place another order.',
                        ),
                    ],
                    const SizedBox(height: 8),
                    if (order.isCancelled)
                      const CustomerStatusBadge(
                        status: 'cancelled',
                        payment: false,
                      )
                    else
                      CustomerStatusBadge(
                        status: order.payment.status,
                        payment: true,
                        cash: order.payment.isCash,
                      ),
                    if (!order.isCancelled &&
                        (order.payment.isCash || order.payment.isVerified)) ...[
                      const SizedBox(height: 10),
                      const Text('Track your order'),
                      Text(
                        orderStatusLabel(order.status),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      ...statuses.asMap().entries.map(
                        (entry) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            entry.key == stage
                                ? Icons.radio_button_checked
                                : entry.key < stage
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: entry.key <= stage
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                          title: Text(orderStatusLabel(entry.value)),
                          subtitle: Text(
                            entry.key == stage
                                ? 'Current stage'
                                : entry.key < stage
                                ? 'Completed'
                                : 'Upcoming',
                          ),
                        ),
                      ),
                    ] else if (order.payment.isAwaitingVerification) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Your payment submission is awaiting vendor verification. Do not make another payment.',
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (order.canCancel)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: _cancelling ? null : () => _cancel(order),
                icon: const Icon(Icons.cancel_outlined),
                label: Text(_cancelling ? 'Cancelling...' : 'Cancel Order'),
              ),
            if (order.isReceived &&
                order.payment.isQr &&
                (order.payment.isPending || order.payment.isRejected))
              _QrPaymentPanel(
                key: ValueKey('${order.orderId}:${order.payment.status}'),
                order: order,
              ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order Summary',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    ...order.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text('${item.quantity} × ${item.name}'),
                            ),
                            Text(item.formattedSubtotal),
                          ],
                        ),
                      ),
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          order.formattedTotal,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Payment Method: ${order.payment.isQr ? 'QR' : 'Cash on Pickup'}',
                    ),
                    if (order.isCancelled)
                      const Text('No payment due.')
                    else
                      Text(paymentStatusLabel(order.payment.status)),
                    if (order.payment.transactionReference?.isNotEmpty == true)
                      Text('Reference: ${order.payment.transactionReference}'),
                    if (!order.isCancelled &&
                        order.payment.isCash &&
                        !order.payment.isVerified)
                      const Text(
                        'Pay at the outlet when collecting your order.',
                      ),
                    if (order.payment.isVerified)
                      const Text('The vendor has confirmed payment.'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    ),
  );
}

class _QrPaymentPanel extends StatefulWidget {
  const _QrPaymentPanel({super.key, required this.order});
  final OrderModel order;
  @override
  State<_QrPaymentPanel> createState() => _QrPaymentPanelState();
}

class _QrPaymentPanelState extends State<_QrPaymentPanel> {
  final _reference = TextEditingController();
  late Future<Uint8List?> _qr = _loadQr();
  final _payments = PaymentService();
  bool _busy = false;
  bool _confirmed = false;
  bool _submitted = false;
  bool _saving = false;

  Future<void> _saveQr(Uint8List bytes) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await Gal.putImageBytes(
        bytes,
        name: 'UniFood-QR-${widget.order.orderId}',
      );
      if (mounted) {
        showTopNotification(context, 'QR code saved to your gallery.');
      }
    } on GalException catch (error) {
      if (mounted) {
        showTopNotification(context, switch (error.type) {
          GalExceptionType.permissionDenied => 'Gallery permission denied. Allow access in device settings to save the QR code.',
          GalExceptionType.notEnoughSpace =>
            'Not enough storage. Free up space and try again.',
          GalExceptionType.notSupportedFormat =>
            'This QR image format cannot be saved.',
          GalExceptionType.unexpected =>
            'Unable to save the QR code. Please try again.',
        }, isError: true);
      }
    } catch (_) {
      if (mounted) {
        showTopNotification(
          context,
          'Unable to save the QR code on this device.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _enlargeQr(Uint8List bytes) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Payment QR code'),
        content: InteractiveViewer(
          child: Image.memory(bytes, fit: BoxFit.contain),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<Uint8List?> _loadQr() async {
    final outlet = await OutletService().getOutletById(widget.order.outletId);
    final path = 'outlets/${widget.order.outletId}/media/payment_qr';
    if (outlet == null || !outlet.isVisible || outlet.paymentQrPath != path) {
      return null;
    }
    return MediaService().getImageBytes(path);
  }

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_confirmed || _submitted) return;
    setState(() => _busy = true);
    try {
      final reference = _reference.text.trim();
      if (widget.order.payment.isRejected) {
        await _payments.resubmitQrPayment(
          orderId: widget.order.orderId,
          transactionReference: reference.isEmpty ? null : reference,
        );
      } else {
        await _payments.submitQrPayment(
          orderId: widget.order.orderId,
          transactionReference: reference.isEmpty ? null : reference,
        );
      }
      if (mounted) {
        setState(() => _submitted = true);
        showTopNotification(context, 'Submitted for vendor verification.');
      }
    } catch (e) {
      if (mounted) {
        showTopNotification(
          context,
          'Unable to submit payment: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rejected = widget.order.payment.isRejected;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              rejected ? 'Resubmit QR Payment' : 'QR Payment',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Amount: ${widget.order.formattedTotal}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (rejected)
              const Text(
                'The vendor rejected the previous submission. Check the original transfer with the vendor before attempting another payment.',
              )
            else
              const Text(
                'Scan the outlet QR using your payment app. If you have already paid, submit the reference without paying again.',
              ),
            const SizedBox(height: 12),
            FutureBuilder<Uint8List?>(
              future: _qr,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final bytes = snapshot.data;
                if (snapshot.hasError || bytes == null || bytes.isEmpty) {
                  return Column(
                    children: [
                      const Text(
                        'The outlet QR could not be loaded. Contact the outlet before paying.',
                      ),
                      TextButton(
                        onPressed: () => setState(() => _qr = _loadQr()),
                        child: const Text('Retry loading QR'),
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    InkWell(
                      onTap: () => _enlargeQr(bytes),
                      child: Image.memory(
                        bytes,
                        width: 230,
                        height: 230,
                        fit: BoxFit.contain,
                        semanticLabel: 'Enlarge payment QR code',
                        errorBuilder: (_, error, stack) =>
                            const Text('Unable to display the outlet QR.'),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap QR code to enlarge',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : () => _saveQr(bytes),
                      icon: const Icon(Icons.save_alt),
                      label: Text(_saving ? 'Saving…' : 'Save QR Code'),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reference,
              enabled: !_busy && !_submitted,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Transaction Reference (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _confirmed,
              onChanged: _busy || _submitted
                  ? null
                  : (value) => setState(() => _confirmed = value ?? false),
              title: const Text('I have completed the payment.'),
            ),
            FilledButton(
              onPressed: _busy || !_confirmed || _submitted ? null : _submit,
              child: Text(
                _busy
                    ? 'Submitting...'
                    : _submitted
                    ? 'Submitted'
                    : rejected
                    ? 'Resubmit Payment'
                    : 'Submit Payment',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Submission does not verify payment. The vendor must confirm it.',
            ),
          ],
        ),
      ),
    );
  }
}
