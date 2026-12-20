import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/menu_item_model.dart';
import 'user_service.dart';
import 'outlet_service.dart';

class MenuService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final UserService _userService = UserService();
  final OutletService _outletService = OutletService();

  CollectionReference<Map<String, dynamic>> get _menuItems =>
      _firestore.collection('menu_items');

  // ==========================================
  // VENDOR ACCESS VALIDATION
  // ==========================================

  Future<String> _requireVendorOutlet() async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      throw StateError('Please sign in first.');
    }

    if (!await _userService.canAccessVendorFeatures()) {
      throw StateError('An approved and active vendor account is required.');
    }

    final outlet = await _outletService.getMyOutlet();

    if (outlet == null) {
      throw StateError('Please create an outlet before managing menu items.');
    }

    if (_auth.currentUser?.uid != uid) {
      throw StateError('Authentication state has changed.');
    }

    return outlet.outletId;
  }

  // ==========================================
  // MENU INFORMATION VALIDATION
  // ==========================================

  void _validateMenuInformation({
    required String name,
    required int priceSen,
    required String category,
  }) {
    if (name.trim().isEmpty) {
      throw ArgumentError('Food item name is required.');
    }

    if (priceSen <= 0) {
      throw ArgumentError('Price must be greater than zero.');
    }

    if (category.trim().isEmpty) {
      throw ArgumentError('Food category is required.');
    }
  }

  // ==========================================
  // MENU ITEM CREATION
  // ==========================================

  Future<String> createMenuItem({
    required String name,
    required String description,
    required int priceSen,
    required String category,
    required bool isAvailable,
    required String imagePath,
  }) async {
    final outletId = await _requireVendorOutlet();

    _validateMenuInformation(
      name: name,
      priceSen: priceSen,
      category: category,
    );

    final menuRef = await _menuItems.add({
      'outlet_ID': outletId,
      'name': name.trim(),
      'description': description.trim(),
      'price_sen': priceSen,
      'category': category.trim(),
      'is_available': isAvailable,
      'image_path': imagePath.trim(),
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });

    return menuRef.id;
  }

  // ==========================================
  // MENU ITEM RETRIEVAL
  // ==========================================

  Future<MenuItemModel?> getMenuItemById(String menuItemId) async {
    final doc = await _menuItems
        .doc(menuItemId)
        .get(const GetOptions(source: Source.server));

    final data = doc.data();

    if (!doc.exists || data == null) {
      return null;
    }

    return MenuItemModel.fromMap(doc.id, data);
  }

  // ==========================================
  // OUTLET MENU RETRIEVAL
  // ==========================================

  Query<Map<String, dynamic>> _menuQuery(
    String outletId, {
    bool availableOnly = false,
  }) {
    Query<Map<String, dynamic>> query = _menuItems.where(
      'outlet_ID',
      isEqualTo: outletId,
    );

    if (availableOnly) {
      query = query.where('is_available', isEqualTo: true);
    }

    return query;
  }

  Future<List<MenuItemModel>> getMenuItemsByOutlet(
    String outletId, {
    bool availableOnly = false,
  }) async {
    final snapshot = await _menuQuery(
      outletId,
      availableOnly: availableOnly,
    ).get(const GetOptions(source: Source.server));

    return snapshot.docs
        .map((doc) => MenuItemModel.fromMap(doc.id, doc.data()))
        .toList();
  }

  Stream<List<MenuItemModel>> watchMenuItemsByOutlet(
    String outletId, {
    bool availableOnly = false,
  }) {
    return _menuQuery(outletId, availableOnly: availableOnly).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs
          .map((doc) => MenuItemModel.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  // ==========================================
  // VENDOR MENU RETRIEVAL
  // ==========================================

  Future<List<MenuItemModel>> getMyMenuItems() async {
    final outletId = await _requireVendorOutlet();

    return getMenuItemsByOutlet(outletId);
  }

  Stream<List<MenuItemModel>> watchMyMenuItems() async* {
    final outletId = await _requireVendorOutlet();

    yield* watchMenuItemsByOutlet(outletId);
  }

  // ==========================================
  // MENU ITEM OWNERSHIP VALIDATION
  // ==========================================

  Future<void> _requireMenuItemOwnership(String menuItemId) async {
    final outletId = await _requireVendorOutlet();

    final menuItem = await getMenuItemById(menuItemId);

    if (menuItem == null) {
      throw StateError('Menu item does not exist.');
    }

    if (menuItem.outletId != outletId) {
      throw StateError('You cannot manage another outlet\'s menu items.');
    }
  }

  // ==========================================
  // MENU INFORMATION MANAGEMENT
  // ==========================================

  Future<void> updateMenuItem({
    required String menuItemId,
    required String name,
    required String description,
    required int priceSen,
    required String category,
    required String imagePath,
  }) async {
    await _requireMenuItemOwnership(menuItemId);

    _validateMenuInformation(
      name: name,
      priceSen: priceSen,
      category: category,
    );

    await _menuItems.doc(menuItemId).update({
      'name': name.trim(),
      'description': description.trim(),
      'price_sen': priceSen,
      'category': category.trim(),
      'image_path': imagePath.trim(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // MENU AVAILABILITY MANAGEMENT
  // ==========================================

  Future<void> setMenuItemAvailability({
    required String menuItemId,
    required bool isAvailable,
  }) async {
    await _requireMenuItemOwnership(menuItemId);

    await _menuItems.doc(menuItemId).update({
      'is_available': isAvailable,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // FOOD SEARCH WITHIN AN OUTLET
  // ==========================================

  Future<List<MenuItemModel>> searchMenuItemsByOutlet({
    required String outletId,
    required String query,
    bool availableOnly = false,
  }) async {
    final keyword = query.trim().toLowerCase();

    final menuItems = await getMenuItemsByOutlet(
      outletId,
      availableOnly: availableOnly,
    );

    if (keyword.isEmpty) {
      return menuItems;
    }

    return menuItems.where((item) {
      return item.name.toLowerCase().contains(keyword) ||
          item.description.toLowerCase().contains(keyword) ||
          item.category.toLowerCase().contains(keyword);
    }).toList();
  }

  // ==========================================
  // CAMPUS-WIDE FOOD SEARCH
  // ==========================================

  Future<List<MenuItemModel>> searchFoodItems(
    String query, {
    bool availableOnly = false,
  }) async {
    final keyword = query.trim();

    if (keyword.isEmpty) {
      return <MenuItemModel>[];
    }

    final outlets = await _outletService.getVisibleOutlets();

    final results = await Future.wait(
      outlets.map(
        (outlet) => searchMenuItemsByOutlet(
          outletId: outlet.outletId,
          query: keyword,
          availableOnly: availableOnly,
        ),
      ),
    );

    return results.expand((items) => items).toList();
  }
}
