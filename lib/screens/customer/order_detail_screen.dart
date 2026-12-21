import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../utils/display_format.dart';

import '../../models/order_model.dart';
import '../../services/media_service.dart';
import '../../services/order_service.dart';
import '../../services/outlet_service.dart';
import '../../services/payment_service.dart';
import 'order_tracking_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final String orderId;
  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late final _orderStream = OrderService().watchOrderById(widget.orderId);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Order Details')),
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
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OrderOutletName(
                      key: ValueKey(order.outletId),
                      outletId: order.outletId,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      orderDisplayReference(order.orderId),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    SelectableText(
                      'Order ID: ${order.orderId}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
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
                          entry.key <= stage
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: entry.key <= stage
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        title: Text(orderStatusLabel(entry.value)),
                      ),
                    ),
                  ],
                ),
              ),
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
                    Text(paymentStatusLabel(order.payment.status)),
                    if (order.payment.transactionReference?.isNotEmpty == true)
                      Text('Reference: ${order.payment.transactionReference}'),
                    if (order.payment.isCash && !order.payment.isVerified)
                      const Text(
                        'Pay at the outlet when collecting your order.',
                      ),
                    if (order.payment.isAwaitingVerification)
                      const Text(
                        'Your payment submission is awaiting vendor verification.',
                      ),
                    if (order.payment.isVerified)
                      const Text('The vendor has confirmed payment.'),
                  ],
                ),
              ),
            ),
            if (order.isReceived &&
                order.payment.isQr &&
                (order.payment.isPending || order.payment.isRejected))
              _QrPaymentPanel(
                key: ValueKey('${order.orderId}:${order.payment.status}'),
                order: order,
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Submitted for vendor verification.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Unable to submit payment: $e')));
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
            else ...[
              const Text(
                'Scan the outlet QR using your payment app. Submit only after paying.',
              ),
              const SizedBox(height: 12),
              FutureBuilder<Uint8List?>(
                future: _qr,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final bytes = snapshot.data;
                  if (snapshot.hasError || bytes == null) {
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
                  return Center(
                    child: Image.memory(
                      bytes,
                      width: 230,
                      height: 230,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          const Text('Unable to display the outlet QR.'),
                    ),
                  );
                },
              ),
            ],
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
