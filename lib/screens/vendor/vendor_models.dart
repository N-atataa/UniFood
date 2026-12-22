// Presentation models mapped from the shared backend models.
import '../../models/menu_item_model.dart';
import '../../models/order_model.dart';

String rm(double value) => 'RM ${value.toStringAsFixed(2)}';

String timeAgo(DateTime? time) {
  if (time == null) return 'Time unavailable';
  final minutes = DateTime.now().difference(time).inMinutes;
  if (minutes < 1) return 'Just now';
  if (minutes < 60) return '$minutes min ago';
  return '${minutes ~/ 60} h ago';
}

String shortId(String id) => id.length > 8 ? id.substring(0, 8) : id;

enum OrderStatus { newOrder, preparing, ready, collected, cancelled }

enum PaymentMethod { qr, cash }

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
    OrderStatus.newOrder => 'Incoming',
    OrderStatus.preparing => 'Preparing',
    OrderStatus.ready => 'Ready for pickup',
    OrderStatus.cancelled => 'Cancelled',
    OrderStatus.collected => 'Completed',
  };
  bool get isActive =>
      this != OrderStatus.collected && this != OrderStatus.cancelled;
}

class VendorMenuItem {
  const VendorMenuItem({
    required this.id,
    required this.name,
    required this.priceSen,
    required this.category,
    required this.description,
    required this.available,
    required this.imagePath,
  });
  factory VendorMenuItem.fromBackend(MenuItemModel item) => VendorMenuItem(
    id: item.menuItemId,
    name: item.name,
    priceSen: item.priceSen,
    category: item.category,
    description: item.description,
    available: item.isAvailable,
    imagePath: item.imagePath,
  );
  final String id;
  final String name;
  final int priceSen;
  final String category;
  final String description;
  final bool available;
  final String imagePath;
  double get price => priceSen / 100;
}

class OrderLine {
  const OrderLine(this.name, this.qty, this.unitPriceSen);
  final String name;
  final int qty;
  final int unitPriceSen;
  double get subtotal => qty * unitPriceSen / 100;
}

class VendorOrder {
  VendorOrder.fromBackend(OrderModel order)
    : id = order.orderId,
      customerName = 'Customer ${shortId(order.customerId)}',
      createdAt = order.submittedAt?.toDate(),
      lines = List.unmodifiable(
        order.items.map(
          (item) => OrderLine(item.name, item.quantity, item.unitPriceSen),
        ),
      ),
      paymentMethod = order.payment.isQr
          ? PaymentMethod.qr
          : PaymentMethod.cash,
      paymentStatus = order.payment.status,
      transactionReference = order.payment.transactionReference,
      totalSen = order.totalAmountSen,
      status = switch (order.status) {
        'received' => OrderStatus.newOrder,
        'preparing' => OrderStatus.preparing,
        'ready_for_pickup' => OrderStatus.ready,
        'cancelled' => OrderStatus.cancelled,
        'collected' => OrderStatus.collected,
        _ => throw StateError('Unrecognised order status: ${order.status}'),
      };

  final String id;
  final String customerName;
  final DateTime? createdAt;
  final List<OrderLine> lines;
  final PaymentMethod paymentMethod;
  final String paymentStatus;
  final String? transactionReference;
  final OrderStatus status;
  final int totalSen;
  bool get paymentVerified => paymentStatus == 'verified';
  bool get isAwaitingVerification => paymentStatus == 'awaiting_verification';
  bool get isRejected => paymentStatus == 'rejected';
  bool get isPending => paymentStatus == 'pending';
  double get total => totalSen / 100;
}
