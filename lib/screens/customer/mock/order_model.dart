class OrderItemSummary {
  final String name;
  final int quantity;
  final double price;

  const OrderItemSummary({
    required this.name,
    required this.quantity,
    required this.price,
  });

  double get lineTotal => price * quantity;
}

class CustomerOrderModel {
  final String orderId;
  final String outletName;
  final List<OrderItemSummary> items;
  final double totalAmount;
  final String paymentMethod;
  final String paymentStatus;
  final String pickupSlot;
  final String notes;
  final DateTime createdAt;
  int currentStageIndex; // 0: Order Received, 1: Preparing, 2: Ready for Pickup

  CustomerOrderModel({
    required this.orderId,
    required this.outletName,
    required this.items,
    required this.totalAmount,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.pickupSlot,
    required this.notes,
    required this.createdAt,
    this.currentStageIndex = 1,
  });
}
