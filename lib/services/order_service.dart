import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/order_model.dart';
import 'user_service.dart';

typedef OrderSnapshot = ({
  List<OrderModel> orders,
  bool fromCache,
  bool pendingWrites,
});

class OrderService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final UserService _userService = UserService();

  static const int maxDistinctItems = 5;
  static const int maxQuantityPerItem = 10;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  // ==========================================
  // ACCOUNT ACCESS VALIDATION
  // ==========================================

  Future<String> _requireCustomerAccess() async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      throw StateError('Please sign in first.');
    }

    if (!await _userService.canAccessCustomerFeatures()) {
      throw StateError('An active customer account is required.');
    }

    if (_auth.currentUser?.uid != uid) {
      throw StateError('Authentication state has changed.');
    }

    return uid;
  }

  Future<String> _requireVendorAccess() async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      throw StateError('Please sign in first.');
    }

    if (!await _userService.canAccessVendorFeatures()) {
      throw StateError('An approved and active vendor account is required.');
    }

    if (_auth.currentUser?.uid != uid) {
      throw StateError('Authentication state has changed.');
    }

    return uid;
  }

  // ==========================================
  // CART VALIDATION
  // ==========================================

  void _validateCart(Map<String, int> cartItems) {
    if (cartItems.isEmpty) {
      throw ArgumentError('The cart cannot be empty.');
    }

    if (cartItems.length > maxDistinctItems) {
      throw ArgumentError(
        'An order can contain up to $maxDistinctItems distinct items.',
      );
    }

    for (final entry in cartItems.entries) {
      if (entry.key.trim().isEmpty) {
        throw ArgumentError('Invalid menu item ID.');
      }

      if (entry.value < 1 || entry.value > maxQuantityPerItem) {
        throw ArgumentError(
          'Item quantity must be between 1 and $maxQuantityPerItem.',
        );
      }
    }
  }

  String generateOrderId() {
    return _orders.doc().id;
  }

  // ==========================================
  // ORDER CREATION
  // ==========================================

  Future<String> createOrder({
    required String outletId,
    required Map<String, int> cartItems,
    required String paymentMethod,
    required int expectedTotalSen,
    required String orderId,
  }) async {
    final customerId = await _requireCustomerAccess();

    final cart = Map<String, int>.of(cartItems);
    _validateCart(cart);

    if (outletId.trim().isEmpty) {
      throw ArgumentError('An outlet is required.');
    }

    if (!['qr', 'cash'].contains(paymentMethod)) {
      throw ArgumentError('Invalid payment method.');
    }

    if (expectedTotalSen <= 0) {
      throw ArgumentError('Invalid checkout total.');
    }

    if (!RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(orderId)) {
      throw ArgumentError('Invalid order ID.');
    }

    final orderRef = _orders.doc(orderId);
    final outletRef = _firestore.collection('outlets').doc(outletId);

    void ensureSameCustomer() {
      if (_auth.currentUser?.uid != customerId) {
        throw StateError('Authentication state has changed.');
      }
    }

    // Validate an existing order against the current submission.
    void validateExistingOrder(Map<String, dynamic> existingData) {
      final existingItems = existingData['items'] as List<dynamic>;

      final sameCart =
          existingItems.length == cart.length &&
          existingItems.every((item) {
            return cart[item['menu_item_ID']] == item['quantity'];
          });

      if (existingData['customer_ID'] == customerId &&
          existingData['outlet_ID'] == outletId &&
          existingData['total_amount_sen'] == expectedTotalSen &&
          existingData['payment']['method'] == paymentMethod &&
          sameCart) {
        return;
      }

      throw StateError(
        'This order ID is already associated with another submission.',
      );
    }

    // ==========================================
    // STAGE 1: EXISTING ORDER CHECK
    // ==========================================

    ensureSameCustomer();

    final existingOrder = await orderRef.get(
      const GetOptions(source: Source.server),
    );

    ensureSameCustomer();

    if (existingOrder.exists) {
      validateExistingOrder(existingOrder.data()!);

      return orderRef.id;
    }

    // ==========================================
    // STAGE 2: CHECKOUT VALIDATION
    // ==========================================

    // Retrieve outlet information outside the transaction.
    final outletSnapshot = await outletRef.get(
      const GetOptions(source: Source.server),
    );

    ensureSameCustomer();

    final outlet = outletSnapshot.data();

    if (!outletSnapshot.exists || outlet == null) {
      throw StateError('Outlet does not exist.');
    }

    if (outlet['is_visible'] != true) {
      throw StateError('This outlet is unavailable.');
    }

    if (outlet['is_open'] != true) {
      throw StateError('This outlet is currently closed.');
    }

    if (paymentMethod == 'qr') {
      final expectedQrPath = 'outlets/$outletId/media/payment_qr';

      if (outlet['payment_qr_path'] != expectedQrPath) {
        throw StateError('QR payment is unavailable for this outlet.');
      }

      final qrSnapshot = await _firestore
          .doc(expectedQrPath)
          .get(const GetOptions(source: Source.server));

      ensureSameCustomer();

      if (!qrSnapshot.exists) {
        throw StateError('QR payment is unavailable for this outlet.');
      }
    }

    final vendorId = outlet['vendor_ID'] as String;

    final items = <Map<String, dynamic>>[];
    int totalAmountSen = 0;

    // Retrieve current menu information outside the transaction.
    for (final entry in cart.entries) {
      ensureSameCustomer();

      final menuRef = _firestore.collection('menu_items').doc(entry.key);

      final menuSnapshot = await menuRef.get(
        const GetOptions(source: Source.server),
      );

      ensureSameCustomer();

      final menu = menuSnapshot.data();

      if (!menuSnapshot.exists || menu == null) {
        throw StateError('A menu item no longer exists.');
      }

      if (menu['outlet_ID'] != outletId) {
        throw StateError('All items must belong to the selected outlet.');
      }

      if (menu['is_available'] != true) {
        throw StateError('${menu['name']} is currently unavailable.');
      }

      final priceSen = menu['price_sen'];

      if (priceSen is! int || priceSen <= 0) {
        throw StateError('Invalid menu item price.');
      }

      final quantity = entry.value;

      items.add({
        'menu_item_ID': menuSnapshot.id,
        'name': menu['name'],
        'unit_price_sen': priceSen,
        'quantity': quantity,
      });

      totalAmountSen += priceSen * quantity;
    }

    if (totalAmountSen != expectedTotalSen) {
      throw StateError('Menu prices have changed. Please review your cart.');
    }

    // ==========================================
    // STAGE 3: ATOMIC ORDER CREATION
    // ==========================================

    ensureSameCustomer();

    await _firestore.runTransaction<void>((transaction) async {
      ensureSameCustomer();

      // Recheck the order ID to prevent concurrent duplicates.
      final concurrentOrder = await transaction.get(orderRef);

      ensureSameCustomer();

      if (concurrentOrder.exists) {
        validateExistingOrder(concurrentOrder.data()!);

        return;
      }

      // Firestore security rules independently validate the
      // current outlet, vendor, menu items, prices and total.
      transaction.set(orderRef, {
        'customer_ID': customerId,
        'vendor_ID': vendorId,
        'outlet_ID': outletId,
        'items': items,
        'total_amount_sen': totalAmountSen,
        'status': 'received',
        'payment': {
          'method': paymentMethod,
          'status': 'pending',
          'transaction_reference': null,
          'verified_by': null,
          'verified_at': null,
        },
        'submitted_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    });

    return orderRef.id;
  }

  // ==========================================
  // INDIVIDUAL ORDER RETRIEVAL
  // ==========================================

  Future<void> cancelOrder(
    String orderId, {
    required bool confirmedNoTransfer,
  }) async {
    final uid = await _requireCustomerAccess();
    final ref = _orders.doc(orderId);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      final data = snapshot.data();
      if (_auth.currentUser?.uid != uid ||
          data == null ||
          data['customer_ID'] != uid) {
        throw StateError('This order is unavailable for cancellation.');
      }
      final order = OrderModel.fromMap(snapshot.id, data);
      if (!order.canCancel || (order.payment.isQr && !confirmedNoTransfer)) {
        throw StateError('This order can no longer be cancelled.');
      }
      transaction.update(ref, {
        'status': 'cancelled',
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<OrderModel?> getOrderById(String orderId) async {
    final doc = await _orders
        .doc(orderId)
        .get(const GetOptions(source: Source.server));

    final data = doc.data();

    if (!doc.exists || data == null) {
      return null;
    }

    return OrderModel.fromMap(doc.id, data);
  }

  Stream<OrderModel?> watchOrderById(String orderId) {
    return _orders.doc(orderId).snapshots().map((doc) {
      final data = doc.data();

      if (!doc.exists || data == null) {
        return null;
      }

      return OrderModel.fromMap(doc.id, data);
    });
  }

  // ==========================================
  // ORDER QUERY HELPERS
  // ==========================================

  Query<Map<String, dynamic>> _customerOrders(String customerId) {
    return _orders.where('customer_ID', isEqualTo: customerId);
  }

  Query<Map<String, dynamic>> _vendorOrders(String vendorId) {
    return _orders.where('vendor_ID', isEqualTo: vendorId);
  }

  List<OrderModel> _mapOrders(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final orders = snapshot.docs
        .map((doc) => OrderModel.fromMap(doc.id, doc.data()))
        .toList();

    // Most recent orders first.
    orders.sort((a, b) {
      final aTime = a.submittedAt?.millisecondsSinceEpoch ?? 0;
      final bTime = b.submittedAt?.millisecondsSinceEpoch ?? 0;

      return bTime.compareTo(aTime);
    });

    return orders;
  }

  // ==========================================
  // CUSTOMER ORDER HISTORY
  // ==========================================

  Future<List<OrderModel>> getMyCustomerOrders() async {
    final customerId = await _requireCustomerAccess();

    final snapshot = await _customerOrders(customerId)
        .get(const GetOptions(source: Source.server));

    return _mapOrders(snapshot);
  }

  Stream<List<OrderModel>> watchMyCustomerOrders() =>
      watchMyCustomerOrderSnapshots().map((snapshot) => snapshot.orders);

  Stream<OrderSnapshot> watchMyCustomerOrderSnapshots() async* {
    final uid = await _requireCustomerAccess();
    yield* _watchOrderSnapshots(_customerOrders(uid));
  }

  // ==========================================
  // VENDOR ORDER MANAGEMENT
  // ==========================================

  Future<List<OrderModel>> getMyVendorOrders() async {
    final vendorId = await _requireVendorAccess();

    final snapshot = await _vendorOrders(vendorId)
        .get(const GetOptions(source: Source.server));

    return _mapOrders(snapshot);
  }

  Stream<List<OrderModel>> watchMyVendorOrders() =>
      watchMyVendorOrderSnapshots().map((snapshot) => snapshot.orders);

  Stream<OrderSnapshot> watchMyVendorOrderSnapshots() async* {
    final vendorId = await _requireVendorAccess();
    yield* _watchOrderSnapshots(_vendorOrders(vendorId));
  }

  Stream<OrderSnapshot> _watchOrderSnapshots(
    Query<Map<String, dynamic>> query,
  ) => query
      .snapshots(includeMetadataChanges: true)
      .map(
        (snapshot) => (
          orders: _mapOrders(snapshot),
          fromCache: snapshot.metadata.isFromCache,
          pendingWrites: snapshot.metadata.hasPendingWrites,
        ),
      );

  // ==========================================
  // ORDER STATUS MANAGEMENT
  // ==========================================

  Future<void> updateOrderStatus({
    required String orderId,
    required String newStatus,
  }) async {
    final vendorId = await _requireVendorAccess();
    final orderRef = _orders.doc(orderId);

    await _firestore.runTransaction((transaction) async {
      if (_auth.currentUser?.uid != vendorId) {
        throw StateError('Authentication state has changed.');
      }

      final snapshot = await transaction.get(orderRef);

      if (_auth.currentUser?.uid != vendorId) {
        throw StateError('Authentication state has changed.');
      }

      final data = snapshot.data();

      if (!snapshot.exists || data == null) {
        throw StateError('Order does not exist.');
      }

      final order = OrderModel.fromMap(snapshot.id, data);

      if (order.vendorId != vendorId) {
        throw StateError('You cannot manage another vendor\'s orders.');
      }

      const transitions = {
        'received': 'preparing',
        'preparing': 'ready_for_pickup',
        'ready_for_pickup': 'collected',
      };

      if (transitions[order.status] != newStatus) {
        throw StateError('Invalid order status transition.');
      }

      if (order.payment.isQr && !order.payment.isVerified) {
        throw StateError('QR payment must be verified first.');
      }

      if (newStatus == 'collected' && !order.payment.isVerified) {
        throw StateError('Payment must be confirmed before collection.');
      }

      transaction.update(orderRef, {
        'status': newStatus,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }
}
