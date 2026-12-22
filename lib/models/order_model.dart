import 'package:cloud_firestore/cloud_firestore.dart';

import 'order_item_model.dart';
import 'payment_model.dart';

class OrderModel {
  final String orderId;
  final String customerId;
  final String vendorId;
  final String outletId;
  final List<OrderItemModel> items;
  final PaymentModel payment;
  final int totalAmountSen;
  final String status;
  final Timestamp? submittedAt;
  final Timestamp? updatedAt;

  const OrderModel({
    required this.orderId,
    required this.customerId,
    required this.vendorId,
    required this.outletId,
    required this.items,
    required this.payment,
    required this.totalAmountSen,
    this.status = 'received',
    this.submittedAt,
    this.updatedAt,
  });

  // Convert Firestore data into an OrderModel object.
  factory OrderModel.fromMap(String orderId, Map<String, dynamic> map) {
    return OrderModel(
      orderId: orderId,
      customerId: map['customer_ID'] as String,
      vendorId: map['vendor_ID'] as String,
      outletId: map['outlet_ID'] as String,
      items: (map['items'] as List)
          .map(
            (item) =>
                OrderItemModel.fromMap(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
      payment: PaymentModel.fromMap(
        Map<String, dynamic>.from(map['payment'] as Map),
      ),
      totalAmountSen: map['total_amount_sen'] as int,
      status: map['status'] as String,
      submittedAt: map['submitted_at'] as Timestamp?,
      updatedAt: map['updated_at'] as Timestamp?,
    );
  }

  // Convert an OrderModel into a Firestore-compatible Map.
  Map<String, dynamic> toMap() {
    return {
      'customer_ID': customerId,
      'vendor_ID': vendorId,
      'outlet_ID': outletId,
      'items': items.map((item) => item.toMap()).toList(),
      'payment': payment.toMap(),
      'total_amount_sen': totalAmountSen,
      'status': status,
      'submitted_at': submittedAt,
      'updated_at': updatedAt,
    };
  }

  // Calculate the total quantity of items ordered.
  int get totalQuantity =>
      items.fold(0, (total, item) => total + item.quantity);

  // Calculate the total amount from individual order items.
  int get calculatedTotalSen =>
      items.fold(0, (total, item) => total + item.subtotalSen);

  // Check whether the stored total matches the calculated total.
  bool get hasValidTotal => totalAmountSen == calculatedTotalSen;

  // Format the total amount in Ringgit.
  String get formattedTotal => 'RM${(totalAmountSen / 100).toStringAsFixed(2)}';

  // Helper getters for order statuses.
  bool get isReceived => status == 'received';
  bool get isPreparing => status == 'preparing';
  bool get isReadyForPickup => status == 'ready_for_pickup';
  bool get isCollected => status == 'collected';
  bool get isCancelled => status == 'cancelled';

  bool get isTerminal => isCollected || isCancelled;

  bool get canCancel =>
      isReceived && payment.isPending && (payment.isCash || payment.isQr);
}
