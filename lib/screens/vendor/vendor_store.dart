import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/menu_item_model.dart';
import '../../models/order_model.dart';
import '../../models/outlet_model.dart';
import '../../services/auth_service.dart';
import '../../services/media_service.dart';
import '../../services/menu_service.dart';
import '../../services/order_service.dart';
import '../../services/outlet_service.dart';
import '../../services/payment_service.dart';
import 'vendor_models.dart';

/// One store per signed-in vendor session; no sample data or shared singleton.
class VendorStore extends ChangeNotifier {
  VendorStore({this.onOrderNotice}) : _uid = AuthService().currentUserId;

  final ValueChanged<String>? onOrderNotice;
  final String? _uid;
  final _auth = AuthService();
  final _outlets = OutletService();
  final _menuService = MenuService();
  final _orderService = OrderService();
  final _payments = PaymentService();
  final _media = MediaService();

  StreamSubscription<OutletModel?>? _outletSub;
  StreamSubscription<List<MenuItemModel>>? _menuSub;
  StreamSubscription<
    ({List<OrderModel> orders, bool fromCache, bool pendingWrites})
  >?
  _orderSub;
  OutletModel? _outlet;
  List<VendorMenuItem> _menu = [];
  List<VendorOrder> _orders = [];
  bool _outletLoaded = false;
  bool _menuLoaded = false;
  bool _ordersLoaded = false;
  bool _disposed = false;
  bool _busy = false;
  Object? _error;
  int _generation = 0;

  OutletModel? get outlet => _outlet;
  List<VendorMenuItem> get menu => List.unmodifiable(_menu);
  List<VendorOrder> get orders => List.unmodifiable(_orders);
  bool get loading =>
      !_outletLoaded || (_outlet != null && (!_menuLoaded || !_ordersLoaded));
  bool get busy => _busy;
  Object? get error => _error;
  int countWhere(OrderStatus status) =>
      _orders.where((order) => order.status == status).length;
  int get newOrderCount => countWhere(OrderStatus.newOrder);
  double get verifiedSales =>
      _orders
          .where((order) => order.paymentVerified)
          .fold<int>(0, (sum, order) => sum + order.totalSen) /
      100;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool _active(int generation) =>
      !_disposed &&
      _uid != null &&
      _auth.currentUserId == _uid &&
      generation == _generation;

  void _fail(int generation, Object error) {
    if (!_active(generation)) return;
    _error = error;
    _notify();
  }

  Future<void> start() async {
    if (_disposed || _busy) return;
    final generation = ++_generation;
    _outletLoaded = false;
    _menuLoaded = false;
    _ordersLoaded = false;
    _outlet = null;
    _menu = [];
    _orders = [];
    _error = null;
    _notify();
    await _outletSub?.cancel();
    await _menuSub?.cancel();
    await _orderSub?.cancel();
    _outletSub = null;
    _menuSub = null;
    _orderSub = null;
    if (!_active(generation)) return;
    _outletSub = _outlets.watchMyOutlet().listen((outlet) {
      if (!_active(generation)) return;
      _outlet = outlet;
      _outletLoaded = true;
      if (outlet != null) {
        _menuSub ??= _menuService.watchMyMenuItems().listen((items) {
          if (!_active(generation)) return;
          _menu = items.map(VendorMenuItem.fromBackend).toList();
          _menuLoaded = true;
          _notify();
        }, onError: (Object e) => _fail(generation, e));
        _orderSub ??= _listenToOrders(generation);
      } else {
        unawaited(_menuSub?.cancel());
        unawaited(_orderSub?.cancel());
        _menuSub = null;
        _orderSub = null;
        _menu = [];
        _orders = [];
        _menuLoaded = false;
        _ordersLoaded = false;
      }
      _notify();
    }, onError: (Object e) => _fail(generation, e));
  }

  StreamSubscription<
    ({List<OrderModel> orders, bool fromCache, bool pendingWrites})
  >
  _listenToOrders(int generation) {
    Map<String, String>? previous;
    var cancellable = <String>{};
    return _orderService.watchMyVendorOrderSnapshots().listen((snapshot) {
      if (!_active(generation)) return;
      try {
        final orders = snapshot.orders;
        _orders = orders.map(VendorOrder.fromBackend).toList();
        _ordersLoaded = true;
        if (snapshot.fromCache) {
          // A reconnect may deliver historical changes. Start silently again.
          previous = null;
        } else if (!snapshot.pendingWrites) {
          final baseline = previous;
          final previouslyCancellable = cancellable;
          cancellable = {
            for (final order in orders)
              if (order.canCancel) order.orderId,
          };
          previous = {
            for (final order in orders) order.orderId: order.payment.status,
          };
          if (baseline != null) {
            final notice = vendorOrderNotice(
              baseline,
              orders,
              previouslyCancellable: previouslyCancellable,
            );
            if (notice != null) onOrderNotice?.call(notice);
          }
        }
        _notify();
      } catch (e) {
        _fail(generation, e);
      }
    }, onError: (Object e) => _fail(generation, e));
  }

  void _requireSession() {
    if (_disposed || _uid == null || _auth.currentUserId != _uid) {
      throw StateError('Your session has changed. Sign in again.');
    }
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    _requireSession();
    if (_busy) throw StateError('Please wait for the current action.');
    if (_error != null || loading) {
      throw StateError(
        'Current vendor data is unavailable. Retry loading it first.',
      );
    }
    _busy = true;
    _notify();
    try {
      return await action();
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> saveOutlet({
    required String name,
    required String address,
    required String description,
    required double latitude,
    required double longitude,
    required String openingTime,
    required String closingTime,
    required List<String> operatingDays,
  }) => _run(() async {
    final current = await _outlets.getMyOutlet();
    _requireSession();
    if (current == null) {
      await _outlets.createOutlet(
        name: name,
        address: address,
        description: description,
        latitude: latitude,
        longitude: longitude,
        openingTime: openingTime,
        closingTime: closingTime,
        operatingDays: operatingDays,
        imagePath: '',
        paymentQrPath: '',
      );
    } else {
      await _outlets.updateOutletInformation(
        name: name,
        address: address,
        description: description,
        latitude: latitude,
        longitude: longitude,
        openingTime: openingTime,
        closingTime: closingTime,
        operatingDays: operatingDays,
        imagePath: current.imagePath,
        paymentQrPath: current.paymentQrPath,
      );
    }
  });

  Future<void> setOpen(bool value) => _run(() => _outlets.setOutletOpen(value));

  Future<String> saveMenuItem({
    required String? id,
    required String name,
    required int priceSen,
    required String category,
    required String description,
    required bool available,
  }) => _run(() async {
    if (id == null) {
      return _menuService.createMenuItem(
        name: name,
        description: description,
        priceSen: priceSen,
        category: category,
        isAvailable: available,
        imagePath: '',
      );
    } else {
      final current = await _menuService.getMenuItemById(id);
      _requireSession();
      if (current == null) throw StateError('This menu item no longer exists.');
      await _menuService.updateMenuItem(
        menuItemId: id,
        name: name,
        description: description,
        priceSen: priceSen,
        category: category,
        imagePath: current.imagePath,
      );
      _requireSession();
      if (current.isAvailable != available) {
        await _menuService.setMenuItemAvailability(
          menuItemId: id,
          isAvailable: available,
        );
      }
      return id;
    }
  });

  Future<void> setAvailable(String id, bool value) => _run(
    () => _menuService.setMenuItemAvailability(
      menuItemId: id,
      isAvailable: value,
    ),
  );

  Future<void> setOrderStatus(String id, OrderStatus status) => _run(
    () => _orderService.updateOrderStatus(
      orderId: id,
      newStatus: switch (status) {
        OrderStatus.newOrder => 'received',
        OrderStatus.preparing => 'preparing',
        OrderStatus.ready => 'ready_for_pickup',
        OrderStatus.cancelled => throw StateError(
          'Only customers can cancel orders.',
        ),
        OrderStatus.collected => 'collected',
      },
    ),
  );

  Future<void> verifyQr(String id) =>
      _run(() => _payments.verifyQrPayment(orderId: id));
  Future<void> rejectQr(String id) =>
      _run(() => _payments.rejectQrPayment(orderId: id));
  Future<void> collectCash(String id) =>
      _run(() => _payments.confirmCashPaymentAndCollect(orderId: id));

  Future<String> uploadOutletPhoto(Uint8List bytes) =>
      _run(() => _media.uploadOutletImage(bytes));
  Future<String> uploadQr(Uint8List bytes) =>
      _run(() => _media.uploadPaymentQr(bytes));
  Future<String> uploadMenuPhoto(String id, Uint8List bytes) =>
      _run(() => _media.uploadMenuItemImage(menuItemId: id, bytes: bytes));

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    unawaited(_outletSub?.cancel());
    unawaited(_menuSub?.cancel());
    unawaited(_orderSub?.cancel());
    super.dispose();
  }
}

// Compare only order identity and payment state; timestamps are not events.
String? vendorOrderNotice(
  Map<String, String> previous,
  List<OrderModel> orders, {
  Set<String> previouslyCancellable = const {},
}) {
  var cash = 0;
  var qr = 0;
  var cancellations = 0;
  for (final order in orders) {
    if (order.isCancelled && previouslyCancellable.contains(order.orderId)) {
      cancellations++;
    }
    if (!order.isReceived) continue;
    final before = previous[order.orderId];
    if (order.payment.isCash && order.payment.isPending && before == null) {
      cash++;
    }
    if (order.payment.isQr &&
        order.payment.isAwaitingVerification &&
        before != 'awaiting_verification') {
      qr++;
    }
  }
  final messages = [
    if (cancellations > 0)
      cancellations == 1
          ? "Customer cancelled an order. Check History."
          : "$cancellations orders cancelled. Check History.",
    if (cash > 0)
      cash == 1
          ? 'New cash-on-pickup order.'
          : '$cash new cash-on-pickup orders.',
    if (qr > 0)
      qr == 1
          ? 'QR payment submitted for verification.'
          : '$qr QR payments submitted for verification.',
  ];
  return messages.isEmpty ? null : messages.join(' ');
}
