
class OrderItemModel {
  final String menuItemId;
  final String name;
  final int unitPriceSen;
  final int quantity;

  const OrderItemModel({
    required this.menuItemId,
    required this.name,
    required this.unitPriceSen,
    required this.quantity,
  });

  // Convert an embedded Firestore Map into an OrderItemModel.
  factory OrderItemModel.fromMap(Map<String, dynamic> map) {
    return OrderItemModel(
      menuItemId: map['menu_item_ID'] as String,
      name: map['name'] as String,
      unitPriceSen: map['unit_price_sen'] as int,
      quantity: map['quantity'] as int,
    );
  }

  // Convert an OrderItemModel into an embedded Map.
  Map<String, dynamic> toMap() {
    return {
      'menu_item_ID': menuItemId,
      'name': name,
      'unit_price_sen': unitPriceSen,
      'quantity': quantity,
    };
  }

  // Calculate the subtotal in sen.
  int get subtotalSen => unitPriceSen * quantity;

  // Format the unit price and subtotal in Ringgit.
  String get formattedUnitPrice =>
      'RM${(unitPriceSen / 100).toStringAsFixed(2)}';

  String get formattedSubtotal =>
      'RM${(subtotalSen / 100).toStringAsFixed(2)}';
}
