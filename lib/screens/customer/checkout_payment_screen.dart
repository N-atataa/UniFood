import 'package:material_ui/material_ui.dart';

import '../../models/outlet_model.dart';
import '../../services/order_service.dart';
import 'customer_cart.dart';
import 'checkout_progress.dart';
import '../../widgets/top_notification.dart';

class CheckoutPaymentScreen extends StatefulWidget {
  const CheckoutPaymentScreen({
    super.key,
    required this.cart,
    required this.outlet,
    required this.totalSen,
    this.summaryLines = const [],
  });
  final CustomerCart cart;
  final OutletModel? outlet;
  final int totalSen;
  final List<String> summaryLines;
  @override
  State<CheckoutPaymentScreen> createState() => _CheckoutPaymentScreenState();
}

class _CheckoutPaymentScreenState extends State<CheckoutPaymentScreen> {
  final _orders = OrderService();
  late String _method = widget.cart.attempt?.method ?? 'cash';
  bool _busy = false;
  String? _error;

  Future<void> _placeOrder() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    CheckoutAttempt? attempt;
    try {
      final currentAttempt = widget.cart.beginCheckout(
        _method,
        widget.totalSen,
      );
      attempt = currentAttempt;
      final id = await _orders.createOrder(
        outletId: currentAttempt.outletId,
        cartItems: currentAttempt.quantities,
        paymentMethod: currentAttempt.method,
        expectedTotalSen: currentAttempt.totalSen,
        orderId: currentAttempt.orderId,
      );
      widget.cart.complete(currentAttempt);
      if (!mounted) return;
      setState(() => _busy = false);
      Navigator.pop(context, id);
    } catch (e) {
      // Keep the same ID after ambiguous errors. Clear only when a validation
      // failure is followed by a successful server read confirming no order.
      var canEdit = attempt == null;
      if (attempt != null && (e is StateError || e is ArgumentError)) {
        try {
          if (await _orders.getOrderById(attempt.orderId) == null) {
            widget.cart.release(attempt);
            canEdit = true;
          }
        } catch (_) {
          // Server confirmation unavailable. Preserve the attempt.
        }
      }
      if (mounted) {
        setState(() {
          _error = canEdit
              ? 'Checkout could not be completed: $e. Return to your cart to review the current menu and total.'
              : 'Order not confirmed: $e. Retry this same checkout rather than creating a new order.';
        });
        showTopNotification(
          context,
          canEdit
              ? 'Review your cart before trying again.'
              : 'Order not confirmed. Retry the same checkout.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final attempt = widget.cart.attempt;
    final locked = attempt != null;
    final total = attempt?.totalSen ?? widget.totalSen;
    final outlet = widget.outlet;
    final qrAvailable =
        outlet != null &&
        outlet.paymentQrPath == 'outlets/${outlet.outletId}/media/payment_qr';
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Checkout & Payment'),
          automaticallyImplyLeading: !_busy,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const CheckoutProgress(CheckoutStage.payment),
              const SizedBox(height: 12),
              Card(
                color: Colors.white,
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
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
                      Text(widget.cart.outletName ?? 'Your outlet'),
                      Text('${widget.cart.count} item(s)'),
                      for (final line in widget.summaryLines)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(line),
                        ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Amount'),
                          Text(
                            formatSen(total),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Payment Method',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              RadioGroup<String>(
                groupValue: _method,
                onChanged: (value) {
                  if (value != null && !_busy && !locked) {
                    setState(() => _method = value);
                  }
                },
                child: Column(
                  children: [
                    Card(
                      color: Colors.white,
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: RadioListTile<String>(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        value: 'cash',
                        enabled: !_busy && !locked,
                        title: const Text('Cash on Pickup'),
                        subtitle: const Text(
                          'Pay at the outlet when collecting your order.',
                        ),
                        secondary: const Icon(Icons.payments_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Card(
                      color: Colors.white,
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: RadioListTile<String>(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        value: 'qr',
                        enabled: !_busy && !locked && qrAvailable,
                        title: const Text('QR Payment'),
                        subtitle: Text(
                          qrAvailable || attempt?.method == 'qr'
                              ? 'View the outlet QR and submit payment after placing the order.'
                              : 'QR payment is not currently available.',
                        ),
                        secondary: const Icon(Icons.qr_code),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text('Pickup is at the outlet when your order is ready.'),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed:
                    _busy ||
                        (_method == 'qr' && !qrAvailable && !locked) ||
                        (_error != null && !locked)
                    ? null
                    : _placeOrder,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        locked
                            ? 'Retry checkout'
                            : (_method == 'qr'
                                  ? 'Continue to Payment'
                                  : 'Place Order'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
