import 'package:flutter/foundation.dart';

import 'vendor_models.dart';

/// In-memory data store for the vendor screens.
///
/// Holds SAMPLE data so every screen works without a backend.
/// TODO(backend): replace the bodies of these methods with the real
/// Firestore/auth calls once the backend teammate shares the data structure.
class VendorStore extends ChangeNotifier {
  VendorStore._();
  static final VendorStore instance = VendorStore._();

  VendorOutlet outlet = VendorOutlet(
    name: 'Sample Campus Cafe',
    location: 'Block A, Student Centre',
    phone: '0123456789',
    openTime: '8:00 AM',
    closeTime: '6:00 PM',
    isOpen: true,
  );

  final List<VendorMenuItem> menu = [
    const VendorMenuItem(
      id: 'm1',
      name: 'Nasi Lemak Ayam',
      price: 7.50,
      category: 'Rice',
      description: 'Coconut rice with fried chicken and sambal.',
      available: true,
    ),
    const VendorMenuItem(
      id: 'm2',
      name: 'Mee Goreng',
      price: 6.00,
      category: 'Noodles',
      description: 'Stir-fried yellow noodles.',
      available: true,
    ),
    const VendorMenuItem(
      id: 'm3',
      name: 'Teh Tarik',
      price: 2.50,
      category: 'Drinks',
      description: 'Hot pulled milk tea.',
      available: true,
    ),
    const VendorMenuItem(
      id: 'm4',
      name: 'Cucur Udang',
      price: 3.00,
      category: 'Snacks',
      description: 'Prawn fritters.',
      available: false,
    ),
    const VendorMenuItem(
      id: 'm5',
      name: 'Cendol',
      price: 4.50,
      category: 'Desserts',
      description: 'Shaved ice with coconut milk and palm sugar.',
      available: true,
    ),
  ];

  final List<VendorOrder> orders = [
    VendorOrder(
      id: 'A101',
      customerName: 'Aina',
      createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
      lines: const [
        OrderLine('Nasi Lemak Ayam', 2, 7.50),
        OrderLine('Teh Tarik', 2, 2.50),
      ],
      paymentMethod: PaymentMethod.qr,
    ),
    VendorOrder(
      id: 'A102',
      customerName: 'Farid',
      createdAt: DateTime.now().subtract(const Duration(minutes: 18)),
      lines: const [
        OrderLine('Mee Goreng', 1, 6.00),
        OrderLine('Teh Tarik', 1, 2.50),
      ],
      paymentMethod: PaymentMethod.cash,
      status: OrderStatus.preparing,
    ),
    VendorOrder(
      id: 'A103',
      customerName: 'Siti',
      createdAt: DateTime.now().subtract(const Duration(minutes: 40)),
      lines: const [OrderLine('Cendol', 1, 4.50)],
      paymentMethod: PaymentMethod.qr,
      status: OrderStatus.ready,
      paymentVerified: true,
    ),
    VendorOrder(
      id: 'A099',
      customerName: 'Daniel',
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      lines: const [OrderLine('Nasi Lemak Ayam', 1, 7.50)],
      paymentMethod: PaymentMethod.cash,
      status: OrderStatus.collected,
      paymentVerified: true,
    ),
  ];

  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  int countWhere(OrderStatus status) =>
      orders.where((o) => o.status == status).length;

  int get newOrderCount => countWhere(OrderStatus.newOrder);

  double get verifiedSales => orders
      .where((o) => o.paymentVerified && o.status != OrderStatus.cancelled)
      .fold<double>(0, (sum, o) => sum + o.total);

  void updateOutlet({
    required String name,
    required String location,
    required String phone,
    required String openTime,
    required String closeTime,
  }) {
    // TODO(backend): save outlet details.
    outlet.name = name;
    outlet.location = location;
    outlet.phone = phone;
    outlet.openTime = openTime;
    outlet.closeTime = closeTime;
    notifyListeners();
  }

  void setOpen(bool value) {
    // TODO(backend): save open/closed status.
    outlet.isOpen = value;
    notifyListeners();
  }

  void saveMenuItem(VendorMenuItem item) {
    // TODO(backend): add or update the menu item.
    final index = menu.indexWhere((m) => m.id == item.id);
    if (index == -1) {
      menu.add(item);
    } else {
      menu[index] = item;
    }
    notifyListeners();
  }

  void setAvailable(String id, bool value) {
    // TODO(backend): save availability.
    final index = menu.indexWhere((m) => m.id == id);
    if (index == -1) return;
    menu[index] = menu[index].copyWith(available: value);
    notifyListeners();
  }

  void deleteMenuItem(String id) {
    // TODO(backend): delete the menu item.
    menu.removeWhere((m) => m.id == id);
    notifyListeners();
  }

  void setOrderStatus(String id, OrderStatus status) {
    // TODO(backend): save order status.
    final index = orders.indexWhere((o) => o.id == id);
    if (index == -1) return;
    orders[index].status = status;
    notifyListeners();
  }

  void confirmPayment(String id) {
    // TODO(backend): save payment verification (QR) or cash record.
    final index = orders.indexWhere((o) => o.id == id);
    if (index == -1) return;
    orders[index].paymentVerified = true;
    notifyListeners();
  }
}