import 'package:flutter/material.dart';
import '../../models/order_model.dart';
import '../../models/outlet_model.dart';

class CheckoutPaymentScreen extends StatefulWidget {
  final List<MapEntry<MenuItemModel, int>> cartEntries;
  final double subtotal;
  final void Function(CustomerOrderModel newOrder) onOrderConfirmed;

  const CheckoutPaymentScreen({
    super.key,
    required this.cartEntries,
    required this.subtotal,
    required this.onOrderConfirmed,
  });

  @override
  State<CheckoutPaymentScreen> createState() => _CheckoutPaymentScreenState();
}

class _CheckoutPaymentScreenState extends State<CheckoutPaymentScreen> {
  String _selectedPaymentMethod = 'DuitNow QR';
  String _selectedPickupTime = 'ASAP (15–20 mins)';
  final TextEditingController _notesController = TextEditingController();
  bool _isSubmitting = false;

  static const List<String> _pickupSlots = [
    'ASAP (15–20 mins)',
    '12:30 PM',
    '1:00 PM',
    '5:30 PM',
  ];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  String _resolveOutletName() {
    if (widget.cartEntries.isEmpty) return 'UNIMAS Cafeteria';
    final firstItemId = widget.cartEntries.first.key.id;
    for (final outlet in sampleOutlets) {
      if (outlet.menuItems.any((m) => m.id == firstItemId)) {
        return outlet.name;
      }
    }
    return 'UNIMAS Cafeteria';
  }

  Future<void> _confirmAndPay() async {
    setState(() => _isSubmitting = true);
    await Future.delayed(const Duration(milliseconds: 500));

    final orderNumber =
        'UF-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';
    final paidAmount = widget.subtotal;
    final paymentMethod = _selectedPaymentMethod;
    final pickupSlot = _selectedPickupTime;
    final notes = _notesController.text.trim();

    final createdOrder = CustomerOrderModel(
      orderId: orderNumber,
      outletName: _resolveOutletName(),
      items: widget.cartEntries
          .map(
            (e) => OrderItemSummary(
              name: e.key.name,
              quantity: e.value,
              price: e.key.price,
            ),
          )
          .toList(),
      totalAmount: paidAmount,
      paymentMethod: paymentMethod,
      paymentStatus:
          paymentMethod == 'DuitNow QR' ? 'Paid (QR)' : 'Pay at Counter',
      pickupSlot: pickupSlot,
      notes: notes,
      createdAt: DateTime.now(),
      currentStageIndex: 1,
    );

    widget.onOrderConfirmed(createdOrder);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          icon: const Icon(
            Icons.check_circle_outline,
            color: Colors.green,
            size: 48,
          ),
          title: const Text(
            'Order Confirmed!',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Order ID: $orderNumber'),
              const SizedBox(height: 6),
              Text('Total: RM ${paidAmount.toStringAsFixed(2)}'),
              Text('Payment: $paymentMethod'),
              Text('Pickup Slot: $pickupSlot'),
              if (notes.isNotEmpty) Text('Notes: $notes'),
              const SizedBox(height: 12),
              Text(
                paymentMethod == 'DuitNow QR'
                    ? 'Payment verified. Your order is now being prepared for self-pickup.'
                    : 'Please prepare exact cash when collecting your order at the counter.',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).pop(true);
              },
              child: const Text('Track Order'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Checkout & Payment',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('1. Cart ✓', style: TextStyle(fontSize: 12)),
                Text(
                  '2. Checkout & Payment',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                Text('3. Confirmation', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Order Summary',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        ...widget.cartEntries.map((entry) {
                          final item = entry.key;
                          final qty = entry.value;
                          final lineTotal = item.price * qty;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${qty}x ${item.name}',
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                                Text(
                                  'RM ${lineTotal.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total (Self-Pickup)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              'RM ${widget.subtotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Self-Pickup Time',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _pickupSlots.map((slot) {
                    return ChoiceChip(
                      label: Text(slot),
                      selected: _selectedPickupTime == slot,
                      onSelected: (_) {
                        setState(() => _selectedPickupTime = slot);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Payment Method',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        value: 'DuitNow QR',
                        groupValue: _selectedPaymentMethod,
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedPaymentMethod = value);
                          }
                        },
                        secondary: const Icon(Icons.qr_code_2),
                        title: const Text(
                          'QR Payment (DuitNow QR)',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text('Instant simulated e-Wallet / bank QR'),
                      ),
                      const Divider(height: 1),
                      RadioListTile<String>(
                        value: 'Cash on Pickup',
                        groupValue: _selectedPaymentMethod,
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedPaymentMethod = value);
                          }
                        },
                        secondary: const Icon(Icons.payments_outlined),
                        title: const Text(
                          'Cash on Pickup',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text('Pay at the cafeteria counter upon pickup'),
                      ),
                    ],
                  ),
                ),
                if (_selectedPaymentMethod == 'DuitNow QR') ...[
                  const SizedBox(height: 12),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Icon(Icons.qr_code_2, size: 110),
                          const SizedBox(height: 8),
                          const Text(
                            'UniFood Campus Merchant QR',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Scan or tap Confirm Payment below (RM ${widget.subtotal.toStringAsFixed(2)})',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                const Text(
                  'Special Instructions (Optional)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'e.g., Kurang pedas, extra sambal, no cutlery...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isSubmitting ? null : _confirmAndPay,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      _isSubmitting
                          ? 'Processing...'
                          : _selectedPaymentMethod == 'DuitNow QR'
                              ? 'Confirm QR Payment • RM ${widget.subtotal.toStringAsFixed(2)}'
                              : 'Confirm Cash Order • RM ${widget.subtotal.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}