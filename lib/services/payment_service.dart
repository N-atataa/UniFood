import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/order_model.dart';
import 'user_service.dart';

class PaymentService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final UserService _userService = UserService();

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  // ==========================================
  // ACCOUNT ACCESS VALIDATION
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

  // ==========================================
  // QR PAYMENT VERIFICATION
  // ==========================================

  Future<void> verifyQrPayment({required String orderId}) async {
    final vendorId = await _requireVendorAccess();
    final orderRef = _orders.doc(orderId);

    await _firestore.runTransaction((transaction) async {
      if (_auth.currentUser?.uid != vendorId) {
        throw StateError('Authentication state has changed.');
      }

      final snapshot = await transaction.get(orderRef);
      final data = snapshot.data();

      if (!snapshot.exists || data == null) {
        throw StateError('Order does not exist.');
      }

      final order = OrderModel.fromMap(snapshot.id, data);

      if (order.vendorId != vendorId) {
        throw StateError('You cannot verify another vendor\'s payments.');
      }

      if (!order.payment.isQr) {
        throw StateError('This order does not use QR payment.');
      }

      if (!order.payment.isAwaitingVerification) {
        throw StateError('This payment is not awaiting verification.');
      }

      if (order.status != 'received') {
        throw StateError('Payment cannot be verified at this order stage.');
      }

      transaction.update(orderRef, {
        'payment.status': 'verified',
        'payment.verified_by': vendorId,
        'payment.verified_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  // ==========================================
  // QR PAYMENT REJECTION
  // ==========================================

  Future<void> rejectQrPayment({required String orderId}) async {
    final vendorId = await _requireVendorAccess();
    final orderRef = _orders.doc(orderId);

    await _firestore.runTransaction((transaction) async {
      if (_auth.currentUser?.uid != vendorId) {
        throw StateError('Authentication state has changed.');
      }

      final snapshot = await transaction.get(orderRef);
      final data = snapshot.data();

      if (!snapshot.exists || data == null) {
        throw StateError('Order does not exist.');
      }

      final order = OrderModel.fromMap(snapshot.id, data);

      if (order.vendorId != vendorId) {
        throw StateError('You cannot reject another vendor\'s payments.');
      }

      if (!order.payment.isQr) {
        throw StateError('This order does not use QR payment.');
      }

      if (!order.payment.isAwaitingVerification) {
        throw StateError('This payment is not awaiting verification.');
      }

      if (order.status != 'received') {
        throw StateError('Payment cannot be rejected at this order stage.');
      }

      transaction.update(orderRef, {
        'payment.status': 'rejected',
        'payment.verified_by': null,
        'payment.verified_at': null,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  // ==========================================
  // INITIAL QR PAYMENT SUBMISSION
  // ==========================================

  Future<void> submitQrPayment({
    required String orderId,
    String? transactionReference,
  }) async {
    final customerId = await _requireCustomerAccess();
    final orderRef = _orders.doc(orderId);

    final reference = transactionReference?.trim();

    if (reference != null && reference.length > 200) {
      throw ArgumentError(
        'Transaction reference cannot exceed 200 characters.',
      );
    }

    await _firestore.runTransaction((transaction) async {
      if (_auth.currentUser?.uid != customerId) {
        throw StateError('Authentication state has changed.');
      }

      final snapshot = await transaction.get(orderRef);
      final data = snapshot.data();

      if (!snapshot.exists || data == null) {
        throw StateError('Order does not exist.');
      }

      final order = OrderModel.fromMap(snapshot.id, data);

      if (order.customerId != customerId) {
        throw StateError('You cannot submit another customer\'s payment.');
      }

      if (!order.payment.isQr) {
        throw StateError('This order does not use QR payment.');
      }

      if (!order.payment.isPending) {
        throw StateError('This payment is no longer pending.');
      }

      if (order.status != 'received') {
        throw StateError('Payment cannot be submitted at this order stage.');
      }

      transaction.update(orderRef, {
        'payment.status': 'awaiting_verification',
        'payment.transaction_reference': reference == null || reference.isEmpty
            ? null
            : reference,
        'payment.verified_by': null,
        'payment.verified_at': null,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  // ==========================================
  // CUSTOMER QR PAYMENT RESUBMISSION
  // ==========================================

  Future<void> resubmitQrPayment({
    required String orderId,
    String? transactionReference,
  }) async {
    final customerId = await _requireCustomerAccess();
    final orderRef = _orders.doc(orderId);

    final reference = transactionReference?.trim();

    if (reference != null && reference.length > 200) {
      throw ArgumentError(
        'Transaction reference cannot exceed 200 characters.',
      );
    }

    await _firestore.runTransaction((transaction) async {
      if (_auth.currentUser?.uid != customerId) {
        throw StateError('Authentication state has changed.');
      }

      final snapshot = await transaction.get(orderRef);
      final data = snapshot.data();

      if (!snapshot.exists || data == null) {
        throw StateError('Order does not exist.');
      }

      final order = OrderModel.fromMap(snapshot.id, data);

      if (order.customerId != customerId) {
        throw StateError('You cannot resubmit another customer\'s payment.');
      }

      if (!order.payment.isQr) {
        throw StateError('This order does not use QR payment.');
      }

      if (!order.payment.isRejected) {
        throw StateError('Only rejected QR payments can be resubmitted.');
      }

      if (order.status != 'received') {
        throw StateError('Payment cannot be resubmitted at this order stage.');
      }

      transaction.update(orderRef, {
        'payment.status': 'awaiting_verification',
        'payment.transaction_reference': reference == null || reference.isEmpty
            ? order.payment.transactionReference
            : reference,
        'payment.verified_by': null,
        'payment.verified_at': null,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  // ==========================================
  // CASH PAYMENT AND ORDER COLLECTION
  // ==========================================

  Future<void> confirmCashPaymentAndCollect({required String orderId}) async {
    final vendorId = await _requireVendorAccess();
    final orderRef = _orders.doc(orderId);

    await _firestore.runTransaction((transaction) async {
      if (_auth.currentUser?.uid != vendorId) {
        throw StateError('Authentication state has changed.');
      }

      final snapshot = await transaction.get(orderRef);
      final data = snapshot.data();

      if (!snapshot.exists || data == null) {
        throw StateError('Order does not exist.');
      }

      final order = OrderModel.fromMap(snapshot.id, data);

      if (order.vendorId != vendorId) {
        throw StateError('You cannot manage another vendor\'s payments.');
      }

      if (!order.payment.isCash) {
        throw StateError('This order does not use cash payment.');
      }

      if (!order.payment.isPending) {
        throw StateError('This payment is not pending.');
      }

      if (order.status != 'ready_for_pickup') {
        throw StateError('The order must be ready for pickup first.');
      }

      transaction.update(orderRef, {
        'payment.status': 'verified',
        'payment.verified_by': vendorId,
        'payment.verified_at': FieldValue.serverTimestamp(),
        'status': 'collected',
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }
}
