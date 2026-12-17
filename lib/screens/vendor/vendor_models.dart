/// Data models for the vendor side of UniFood.
///
/// Kept inside the vendor folder so no shared file is touched.
/// TODO(backend): when the shared models exist in lib/models, map these
/// classes to them (or replace them).

String rm(double value) => 'RM ${value.toStringAsFixed(2)}';

String timeAgo(DateTime time) {
  final minutes = DateTime.now().difference(time).inMinutes;
  if (minutes < 1) return 'Just now';
  if (minutes < 60) return '$minutes min ago';
  return '${minutes ~/ 60} h ago';
}

enum OrderStatus { newOrder, preparing, ready, collected, cancelled }

enum PaymentMethod { qr, cash }

extension OrderStatusX on OrderStatus {
  /// Text shown to the vendor. Wording follows the Task 2 Figma design
  /// (Incoming / Preparing / Ready / Completed).
  /// TODO(backend): keep the enum names above identical to the values
  /// stored in the database and used by the customer app.
  String get label {
    switch (this) {
      case OrderStatus.newOrder:
        return 'Incoming';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.ready:
        return 'Ready for pickup';
      case OrderStatus.collected:
        return 'Completed';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  bool get isActive =>
      this == OrderStatus.newOrder ||
      this == OrderStatus.preparing ||
      this == OrderStatus.ready;
}

class VendorOutlet {
  String name;
  String location;
  String phone;
  String openTime;
  String closeTime;
  bool isOpen;

  VendorOutlet({
    required this.name,
    required this.location,
    required this.phone,
    required this.openTime,
    required this.closeTime,
    required this.isOpen,
  });
}

class VendorMenuItem {
  final String id;
  final String name;
  final double price;
  final String category;
  final String description;
  final bool available;

  const VendorMenuItem({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.description,
    required this.available,
  });

  VendorMenuItem copyWith({bool? available}) {
    return VendorMenuItem(
      id: id,
      name: name,
      price: price,
      category: category,
      description: description,
      available: available ?? this.available,
    );
  }
}

class OrderLine {
  final String name;
  final int qty;
  final double unitPrice;

  const OrderLine(this.name, this.qty, this.unitPrice);

  double get subtotal => qty * unitPrice;
}

class VendorOrder {
  final String id;
  final String customerName;
  final DateTime createdAt;
  final List<OrderLine> lines;
  final PaymentMethod paymentMethod;
  OrderStatus status;
  bool paymentVerified;

  VendorOrder({
    required this.id,
    required this.customerName,
    required this.createdAt,
    required this.lines,
    required this.paymentMethod,
    this.status = OrderStatus.newOrder,
    this.paymentVerified = false,
  });

  double get total => lines.fold<double>(0, (sum, line) => sum + line.subtotal);
}