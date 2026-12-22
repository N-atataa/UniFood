import '../../services/order_service.dart';
import '../../utils/display_format.dart';

class CustomerOrderNotices {
  CustomerOrderNotices(this.uid);
  final String uid;
  Map<String, ({String payment, String status})>? _previous;

  void reset() => _previous = null;

  String? observe(OrderSnapshot snapshot) {
    if (snapshot.fromCache) {
      reset();
      return null;
    }
    if (snapshot.pendingWrites) return null;
    final previous = _previous;
    final current = <String, ({String payment, String status})>{};
    final messages = <String>[];
    for (final order in snapshot.orders) {
      if (order.customerId != uid) continue;
      current[order.orderId] = (
        payment: order.payment.status,
        status: order.status,
      );
      final before = previous?[order.orderId];
      if (before == null) continue;
      final ref = orderDisplayReference(order.orderId);
      if (order.payment.isQr && before.payment == 'awaiting_verification') {
        if (order.payment.isVerified) {
          messages.add('$ref: QR payment verified.');
        }
        if (order.payment.isRejected) {
          messages.add('$ref: Payment rejected. Review it in Orders.');
        }
      }
      if (before.status != order.status && order.isReadyForPickup) {
        messages.add('$ref: Ready for pickup. Check Orders for the location.');
      }
    }
    _previous = current;
    if (messages.isEmpty) return null;
    return messages.length == 1
        ? messages.single
        : '${messages.length} order updates. Open Orders for details.';
  }
}
