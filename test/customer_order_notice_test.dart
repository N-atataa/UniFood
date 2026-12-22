import 'package:flutter_test/flutter_test.dart';
import 'package:unifood/models/order_model.dart';
import 'package:unifood/models/payment_model.dart';
import 'package:unifood/screens/customer/customer_order_notices.dart';
import 'package:unifood/services/order_service.dart';

OrderSnapshot snapshot(
  String payment, {
  String status = 'received',
  String owner = 'alice',
  bool cached = false,
  bool pending = false,
}) => (
  fromCache: cached,
  pendingWrites: pending,
  orders: [
    OrderModel(
      orderId: 'order',
      customerId: owner,
      vendorId: 'vendor',
      outletId: 'outlet',
      items: const [],
      totalAmountSen: 500,
      status: status,
      payment: PaymentModel(method: 'qr', status: payment),
    ),
  ],
);

void main() {
  for (final decision in ['verified', 'rejected']) {
    test('QR $decision only on a confirmed transition', () {
      final notices = CustomerOrderNotices('alice');
      expect(notices.observe(snapshot('awaiting_verification')), isNull);
      expect(notices.observe(snapshot(decision, pending: true)), isNull);
      expect(notices.observe(snapshot(decision)), contains(decision));
      expect(notices.observe(snapshot(decision)), isNull);
    });
  }
  test('pickup transition is scoped to the owner', () {
    final notices = CustomerOrderNotices('alice');
    expect(notices.observe(snapshot('verified', status: 'preparing')), isNull);
    expect(
      notices.observe(snapshot('verified', status: 'ready_for_pickup')),
      contains('Ready for pickup'),
    );
    final other = CustomerOrderNotices('bob');
    expect(other.observe(snapshot('awaiting_verification')), isNull);
    expect(other.observe(snapshot('rejected')), isNull);
    expect(other.observe(snapshot('verified', owner: 'bob')), isNull);
  });
  test('historical and reconnect snapshots silently establish a baseline', () {
    final notices = CustomerOrderNotices('alice');
    expect(
      notices.observe(snapshot('verified', status: 'ready_for_pickup')),
      isNull,
    );
    expect(
      notices.observe(snapshot('awaiting_verification', cached: true)),
      isNull,
    );
    expect(notices.observe(snapshot('rejected')), isNull);
  });
}
