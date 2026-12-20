
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';

class UserService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Reference to the users collection.
  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  // ==========================================
  // USER PROFILE RETRIEVAL
  // ==========================================

  // Retrieve a user profile by UID.
  Future<UserModel?> getUserById(String uid) async {
    final doc = await _users.doc(uid).get(
      const GetOptions(source: Source.server),
    );

    final data = doc.data();

    if (!doc.exists || data == null) {
      return null;
    }

    return UserModel.fromMap(doc.id, data);
  }

  // Retrieve the currently authenticated user's profile.
  Future<UserModel?> getCurrentUser() async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      return null;
    }

    return getUserById(uid);
  }

  // ==========================================
  // REAL-TIME PROFILE MONITORING
  // ==========================================

  // Monitor changes to a user profile.
  Stream<UserModel?> watchUserById(String uid) {
    return _users.doc(uid).snapshots().map((doc) {
      final data = doc.data();

      if (!doc.exists || data == null) {
        return null;
      }

      return UserModel.fromMap(doc.id, data);
    });
  }

  // Monitor the currently authenticated user's profile.
  Stream<UserModel?> watchCurrentUser() {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) {
        return Stream<UserModel?>.value(null);
      }
      return watchUserById(user.uid);
    });
  }

  // ==========================================
  // ROLE-BASED ACCESS
  // ==========================================

  Future<bool> canAccessCustomerFeatures() async {
    final user = await getCurrentUser();

    return user?.canAccessCustomerFeatures ?? false;
  }

  Future<bool> canAccessVendorFeatures() async {
    final user = await getCurrentUser();

    return user?.canAccessVendorFeatures ?? false;
  }

  Future<bool> canAccessAdminFeatures() async {
    final user = await getCurrentUser();

    return user?.canAccessAdminFeatures ?? false;
  }
}
