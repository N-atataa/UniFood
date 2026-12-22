import 'package:flutter_test/flutter_test.dart';
import 'package:unifood/models/order_model.dart';
import 'package:unifood/models/payment_model.dart';
import 'package:unifood/screens/vendor/vendor_store.dart';

OrderModel order(String method, String payment, {String status = 'received'}) =>
    OrderModel(
      orderId: method,
      vendorId: 'v',
      customerId: 'c',
      outletId: 'o',
      items: const [],
      totalAmountSen: 100,
      status: status,
      payment: PaymentModel(method: method, status: payment),
    );

void main() {
  test('cancellation requires a previously cancellable order', () {
    final orders = [order('cash', 'pending', status: 'cancelled')];
    expect(
      vendorOrderNotice(
        {'cash': 'pending'},
        orders,
        previouslyCancellable: {'cash'},
      ),
      contains('cancelled'),
    );
    expect(vendorOrderNotice({'cash': 'pending'}, orders), isNull);
  });
  test('cash and submitted QR events in one snapshot share one banner', () {
    final orders = [
      order('cash', 'pending'),
      order('qr', 'awaiting_verification'),
    ];
    final notice = vendorOrderNotice({}, orders);
    expect(notice, contains('cash-on-pickup'));
    expect(notice, contains('QR payment'));
    expect(
      vendorOrderNotice({
        'cash': 'pending',
        'qr': 'awaiting_verification',
      }, orders),
      isNull,
    );
  });
  test('QR submission and resubmission notify; pending, rejected and terminal orders do not', () {
    for (final before in ['pending', 'rejected']) {
      expect(
        vendorOrderNotice(
          {'qr': before},
          [order('qr', 'awaiting_verification')],
        ),
        isNotNull,
      );
    }
    expect(
      vendorOrderNotice({}, [
        order('qr', 'pending'),
        order('qr', 'rejected'),
        order('cash', 'pending', status: 'cancelled'),
      ]),
      isNull,
    );
  });
}
