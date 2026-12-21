import 'package:flutter/foundation.dart';

import '../../models/menu_item_model.dart';
import '../../models/outlet_model.dart';
import '../../services/order_service.dart';

String formatSen(int sen) => 'RM ${(sen / 100).toStringAsFixed(2)}';

class CheckoutAttempt {
  CheckoutAttempt({
    required this.orderId,
    required this.outletId,
    required Map<String, int> quantities,
    required this.totalSen,
    required this.method,
  }) : quantities = Map.unmodifiable(quantities);

  final String orderId;
  final String outletId;
  final Map<String, int> quantities;
  final int totalSen;
  final String method;
}

class CustomerCart extends ChangeNotifier {
  final Map<String, int> _quantities = {};
  String? _outletId;
  String? _outletName;
  CheckoutAttempt? _attempt;
  bool _disposed = false;

  String? get outletId => _outletId;
  String? get outletName => _outletName;
  Map<String, int> get quantities => Map.unmodifiable(_quantities);
  int get count => _quantities.values.fold(0, (sum, n) => sum + n);
  CheckoutAttempt? get attempt => _attempt;
  bool get isLocked => _attempt != null;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  String? add(OutletModel outlet, MenuItemModel item) {
    if (isLocked) return 'Resume your pending checkout first.';
    if (!outlet.isOpenAndVisible ||
        !item.isAvailable ||
        item.outletId != outlet.outletId) {
      return 'This item is no longer available.';
    }
    if (_outletId != null && _outletId != outlet.outletId) {
      return 'Clear your cart before ordering from another outlet.';
    }
    final qty = _quantities[item.menuItemId] ?? 0;
    if (qty == 0 && _quantities.length >= OrderService.maxDistinctItems) {
      return 'Maximum ${OrderService.maxDistinctItems} different items per order.';
    }
    if (qty >= OrderService.maxQuantityPerItem) {
      return 'Maximum ${OrderService.maxQuantityPerItem} units per item.';
    }
    _outletId = outlet.outletId;
    _outletName = outlet.name;
    _quantities[item.menuItemId] = qty + 1;
    _changed();
    return null;
  }

  void decrease(String itemId) {
    if (isLocked) return;
    final qty = _quantities[itemId] ?? 0;
    if (qty <= 1) {
      _quantities.remove(itemId);
    } else {
      _quantities[itemId] = qty - 1;
    }
    if (_quantities.isEmpty) {
      _outletId = null;
      _outletName = null;
    }
    _changed();
  }

  void clear() {
    if (isLocked) return;
    _quantities.clear();
    _outletId = null;
    _outletName = null;
    _changed();
  }

  CheckoutAttempt beginCheckout(String method, int totalSen) {
    if (_attempt != null) return _attempt!;
    if (_outletId == null || _quantities.isEmpty || totalSen <= 0) {
      throw StateError('Your cart is empty or invalid.');
    }
    final attempt = CheckoutAttempt(
      orderId: OrderService().generateOrderId(),
      outletId: _outletId!,
      quantities: _quantities,
      totalSen: totalSen,
      method: method,
    );
    _attempt = attempt;
    _changed();
    return attempt;
  }

  void release(CheckoutAttempt attempt) {
    if (!identical(_attempt, attempt)) return;
    _attempt = null;
    _changed();
  }

  void complete(CheckoutAttempt attempt) {
    if (!identical(_attempt, attempt)) return;
    _attempt = null;
    clear();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
