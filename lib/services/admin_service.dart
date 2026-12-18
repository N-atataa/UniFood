import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/outlet_model.dart';
import '../models/user_model.dart';

class AdminService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

    CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

    CollectionReference<Map<String, dynamic>> get _outlets =>
      _firestore.collection('outlets');

  // Stream all accounts (customers, vendors, admins).
  Stream<List<UserModel>> watchAllUsers() {
    return _users.snapshots().map(
      (snap) => snap.docs
          .map((doc) => UserModel.fromMap(doc.id, doc.data()))
          .toList(),
    );
  }

  // Stream all outlets (visible and hidden).
  Stream<List<OutletModel>> watchAllOutlets() {
    return _outlets.snapshots().map(
      (snap) => snap.docs
          .map((doc) => OutletModel.fromMap(doc.id, doc.data()))
          .toList(),
    );
  }

  // Approve or reject a vendor account.
  Future<void> setVendorApproval({
    required String uid,
    required String approvalStatus, // 'approved' | 'rejected' | 'pending'
  }) async {
    final adminUid = _auth.currentUser?.uid;
    if (adminUid == null) {
      throw StateError('Admin must be signed in.');
    }

    final isApproved = approvalStatus == 'approved';

    await _users.doc(uid).update({
      'approval_status': approvalStatus,
      'approved_by': isApproved ? adminUid : null,
      'approved_at': isApproved ? FieldValue.serverTimestamp() : null,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // Suspend or reactivate any user account.
  Future<void> setAccountStatus({
    required String uid,
    required String accountStatus, // 'active' | 'suspended'
  }) async {
    await _users.doc(uid).update({
      'account_status': accountStatus,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // Hide or restore an outlet listing.
  Future<void> setOutletVisibility({
    required String outletId,
    required bool isVisible,
  }) async {
    await _outlets.doc(outletId).update({
      'is_visible': isVisible,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }
}