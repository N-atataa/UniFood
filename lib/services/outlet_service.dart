import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/outlet_model.dart';
import 'user_service.dart';

class OutletService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final UserService _userService = UserService();

  CollectionReference<Map<String, dynamic>> get _outlets =>
      _firestore.collection('outlets');

  static const List<String> validOperatingDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  // ==========================================
  // VENDOR ACCESS VALIDATION
  // ==========================================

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
  // OUTLET INFORMATION VALIDATION
  // ==========================================

  bool _isValidTime(String time) {
    return RegExp(r'^([01][0-9]|2[0-3]):[0-5][0-9]$').hasMatch(time);
  }

  void _validateOutletInformation({
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    required String openingTime,
    required String closingTime,
    required List<String> operatingDays,
  }) {
    if (name.trim().isEmpty || address.trim().isEmpty) {
      throw ArgumentError('Outlet name and address are required.');
    }

    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw ArgumentError('Invalid outlet coordinates.');
    }

    if (!_isValidTime(openingTime) || !_isValidTime(closingTime)) {
      throw ArgumentError('Operating hours must use HH:mm format.');
    }

    if (openingTime == closingTime) {
      throw ArgumentError('Opening and closing times must be different.');
    }

    if (operatingDays.isEmpty ||
        operatingDays.any((day) => !validOperatingDays.contains(day))) {
      throw ArgumentError('Please select valid operating days.');
    }
  }

  // ==========================================
  // OUTLET CREATION
  // ==========================================

  Future<String> createOutlet({
    required String name,
    required String address,
    required String description,
    required double latitude,
    required double longitude,
    required String openingTime,
    required String closingTime,
    required List<String> operatingDays,
    required String imagePath,
    required String paymentQrPath,
  }) async {
    final uid = await _requireVendorAccess();

    _validateOutletInformation(
      name: name,
      address: address,
      latitude: latitude,
      longitude: longitude,
      openingTime: openingTime,
      closingTime: closingTime,
      operatingDays: operatingDays,
    );

    final outletRef = _outlets.doc(uid);

    await _firestore.runTransaction((transaction) async {
      final existingOutlet = await transaction.get(outletRef);

      if (existingOutlet.exists) {
        throw StateError('This vendor already has an outlet.');
      }

      transaction.set(outletRef, {
        'vendor_ID': uid,
        'name': name.trim(),
        'address': address.trim(),
        'description': description.trim(),
        'location': GeoPoint(latitude, longitude),
        'is_open': false,
        'is_visible': true,
        'opening_time': openingTime,
        'closing_time': closingTime,
        'operating_days': operatingDays.toSet().toList(),
        'image_path': imagePath.trim(),
        'payment_qr_path': paymentQrPath.trim(),
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    });

    return uid;
  }

  // ==========================================
  // OUTLET RETRIEVAL
  // ==========================================

  Future<OutletModel?> getOutletById(String outletId) async {
    final doc = await _outlets
        .doc(outletId)
        .get(const GetOptions(source: Source.server));

    final data = doc.data();

    if (!doc.exists || data == null) {
      return null;
    }

    return OutletModel.fromMap(doc.id, data);
  }

  Future<OutletModel?> getMyOutlet() async {
    final uid = await _requireVendorAccess();

    return getOutletById(uid);
  }

  // ==========================================
  // REAL-TIME OUTLET MONITORING
  // ==========================================

  Stream<OutletModel?> watchOutletById(String outletId) {
    return _outlets.doc(outletId).snapshots().map((doc) {
      final data = doc.data();

      if (!doc.exists || data == null) {
        return null;
      }

      return OutletModel.fromMap(doc.id, data);
    });
  }

  Stream<OutletModel?> watchMyOutlet() async* {
    final uid = await _requireVendorAccess();

    yield* watchOutletById(uid);
  }

  // ==========================================
  // OUTLET INFORMATION MANAGEMENT
  // ==========================================

  Future<void> updateOutletInformation({
    required String name,
    required String address,
    required String description,
    required double latitude,
    required double longitude,
    required String openingTime,
    required String closingTime,
    required List<String> operatingDays,
    required String imagePath,
    required String paymentQrPath,
  }) async {
    final uid = await _requireVendorAccess();

    _validateOutletInformation(
      name: name,
      address: address,
      latitude: latitude,
      longitude: longitude,
      openingTime: openingTime,
      closingTime: closingTime,
      operatingDays: operatingDays,
    );

    await _outlets.doc(uid).update({
      'name': name.trim(),
      'address': address.trim(),
      'description': description.trim(),
      'location': GeoPoint(latitude, longitude),
      'opening_time': openingTime,
      'closing_time': closingTime,
      'operating_days': operatingDays.toSet().toList(),
      'image_path': imagePath.trim(),
      'payment_qr_path': paymentQrPath.trim(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // OUTLET OPERATING STATUS
  // ==========================================

  Future<void> setOutletOpen(bool isOpen) async {
    final uid = await _requireVendorAccess();

    await _outlets.doc(uid).update({
      'is_open': isOpen,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // CUSTOMER OUTLET DISCOVERY
  // ==========================================

  Query<Map<String, dynamic>> get _visibleOutlets =>
      _outlets.where('is_visible', isEqualTo: true);

  Future<List<OutletModel>> getVisibleOutlets() async {
    final snapshot = await _visibleOutlets.get(
      const GetOptions(source: Source.server),
    );

    return snapshot.docs
        .map((doc) => OutletModel.fromMap(doc.id, doc.data()))
        .toList();
  }

  Stream<List<OutletModel>> watchVisibleOutlets() {
    return _visibleOutlets.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => OutletModel.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  // ==========================================
  // OUTLET SEARCH
  // ==========================================

  Future<List<OutletModel>> searchOutlets(String query) async {
    final keyword = query.trim().toLowerCase();
    final outlets = await getVisibleOutlets();

    if (keyword.isEmpty) {
      return outlets;
    }

    return outlets.where((outlet) {
      return outlet.name.toLowerCase().contains(keyword) ||
          outlet.description.toLowerCase().contains(keyword) ||
          outlet.address.toLowerCase().contains(keyword);
    }).toList();
  }
}
